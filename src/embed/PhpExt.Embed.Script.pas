/// Runs source text with host variables. Values travel base64 encoded, so they
/// can never be interpreted as PHP code.
unit PhpExt.Embed.Script;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Contracts,
  PhpExt.Embed.PhpRuntime,
  PhpExt.Embed.Context;

const
  MaxScriptBytes = 8 * 1024 * 1024;

function IsValidVariableName(const Name: string): Boolean;

/// A PHP expression for these bytes; they are never interpreted as code.
function PhpStringLiteral(const Value: RawByteString): RawByteString;

/// Variables holds name=value lines. UserFile is the script to require.
/// Errors are collected when ReportFile is given.
function BuildBootstrap(Variables: TStrings; const UserFile: string;
  const ReportFile: string = ''; const Prelude: RawByteString = ''): RawByteString;

/// Runs an existing file. Prelude is PHP code that runs before it. Without
/// CollectErrors PHP prints its messages into the output.
function RunScriptFile(const Runtime: IPhpRuntime; const UserFile: string;
  Variables: TStrings; const Prelude: RawByteString = '';
  Context: TPhpRunContext = nil; CollectErrors: Boolean = True): TPhpRunResult;

/// Code is a complete PHP script, including its opening tag.
function RunScript(const Runtime: IPhpRuntime; const Code: RawByteString;
  Variables: TStrings): TPhpRunResult;

/// Syntax check of a complete PHP script; nothing is executed.
function CheckScript(const Runtime: IPhpRuntime; const Code: RawByteString): TPhpRunResult;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  {$IFNDEF FPC}System.NetEncoding{$ELSE}base64{$ENDIF},
  PhpExt.Core.Signature, PhpExt.Embed.TempFile, PhpExt.Embed.Errors,
  PhpExt.Embed.Collector,
  PhpExt.Embed.EmbedError;

const
  MaxReportBytes = 4 * 1024 * 1024;

function EncodeBase64(const Value: RawByteString): RawByteString;
{$IFDEF FPC}
begin
  Result := EncodeStringBase64(AnsiString(Value));
end;
{$ELSE}
var
  Bytes: TBytes;
  Text: string;
begin
  SetLength(Bytes, Length(Value));
  if Length(Value) > 0 then
    Move(Value[1], Bytes[0], Length(Value));
  Text := TNetEncoding.Base64.EncodeBytesToString(Bytes);
  Text := StringReplace(StringReplace(Text, #13, '', [rfReplaceAll]), #10, '', [rfReplaceAll]);
  Result := RawByteString(AnsiString(Text));
end;
{$ENDIF}

function PhpStringLiteral(const Value: RawByteString): RawByteString;
begin
  Result := 'base64_decode(''' + EncodeBase64(Value) + ''')';
end;

function Literal(const Text: string): RawByteString;
begin
  Result := PhpStringLiteral(UTF8Encode(Text));
end;

function IsValidVariableName(const Name: string): Boolean;
begin
  Result := IsValidPhpIdentifier(RawByteString(AnsiString(Name))) and
    (Name[1] <> '_') and (Name <> 'this') and (Name <> 'GLOBALS');
end;

function BuildBootstrap(Variables: TStrings; const UserFile: string;
  const ReportFile: string; const Prelude: RawByteString): RawByteString;
var
  I, Split: Integer;
  Line, Name: string;
begin
  Result := '<?php' + #10;
  if Variables <> nil then
    for I := 0 to Variables.Count - 1 do
    begin
      Line := Variables[I];
      if Line = '' then
        Continue;
      Split := Pos('=', Line);
      Name := Copy(Line, 1, Split - 1);
      if (Split = 0) or not IsValidVariableName(Name) then
        raise EPhpEmbed.CreateFmt('Invalid variable on line %d', [I + 1]);
      Result := Result + '$' + RawByteString(AnsiString(Name)) + ' = ' +
        Literal(Copy(Line, Split + 1, MaxInt)) + ';' + #10;
    end;
  if ReportFile = '' then
    Result := Result + Prelude + 'require ' + Literal(UserFile) + ';' + #10
  else
    Result := Result + CollectorCode(Literal(ReportFile), Literal(UserFile), Prelude);
end;

function ReadReport(const FileName: string): RawByteString;
var
  Stream: TFileStream;
  Size: Int64;
begin
  Stream := TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone);
  try
    Size := Stream.Size;
    if Size > MaxReportBytes then
      Size := MaxReportBytes;
    SetLength(Result, Integer(Size));
    if Size > 0 then
      Stream.ReadBuffer(Result[1], Integer(Size));
  finally
    Stream.Free;
  end;
end;

procedure Remove(const FileName: string);
begin
  if FileName <> '' then
    DeleteFile(FileName);
end;

function ScalarCode(const Item: TPhpNamed): RawByteString;
begin
  case Item.Kind of
    skBool: Result := '(bool)(int)' + PhpStringLiteral(Item.Text);
    skInt: Result := '(int)' + PhpStringLiteral(Item.Text);
    skFloat: Result := '(float)' + PhpStringLiteral(Item.Text);
    skString: Result := PhpStringLiteral(Item.Text);
  else
    Result := 'null';
  end;
end;

procedure CheckNames(Context: TPhpRunContext);
var
  I: Integer;

  procedure Need(const Name: RawByteString; Variable: Boolean);
  begin
    if not IsValidPhpIdentifier(Name) or
       (Variable and not IsValidVariableName(string(Name))) then
      raise EPhpEmbed.CreateFmt('Invalid name: %s', [string(Name)]);
  end;

begin
  for I := 0 to High(Context.Constants) do
    Need(Context.Constants[I].Name, False);
  for I := 0 to High(Context.Variables) do
    Need(Context.Variables[I].Name, True);
  for I := 0 to High(Context.Wanted) do
    Need(Context.Wanted[I], True);
end;

{ PHP code for what the runtime cannot do with engine functions. Names were
  validated, values are base64 encoded. }
function ContextPrelude(Context: TPhpRunContext; const ValueFile: string): RawByteString;
var
  I: Integer;
  Names, Source: RawByteString;
begin
  Result := '';
  if not Context.NativeConstants then
    for I := 0 to High(Context.Constants) do
      Result := Result + 'define(''' + Context.Constants[I].Name + ''', ' +
        ScalarCode(Context.Constants[I]) + ');' + #10;
  if Context.NativeVariables then
    Exit;
  for I := 0 to High(Context.Variables) do
    with Context.Variables[I] do
      if Kind <> skUnassigned then
        if Context.RegisterGlobals then
          Result := Result + '$' + Name + ' = ' + ScalarCode(Context.Variables[I]) + ';' + #10
        else
          Result := Result + '$_GET[''' + Name + '''] = $_REQUEST[''' + Name +
            '''] = ' + ScalarCode(Context.Variables[I]) + ';' + #10;
  if ValueFile = '' then
    Exit;
  Names := '';
  for I := 0 to High(Context.Wanted) do
    Names := Names + '''' + Context.Wanted[I] + ''',';
  if Context.RegisterGlobals then
    Source := '$GLOBALS'
  else
    Source := '$_GET';
  Result := Result +
    'if (function_exists(''register_shutdown_function'') && function_exists(''file_put_contents'')' + #10 +
    '    && function_exists(''base64_encode'')) register_shutdown_function(static function ($file, $names) {' + #10 +
    '  $out = '''';' + #10 +
    '  foreach ($names as $n) {' + #10 +
    '    if (!array_key_exists($n, ' + Source + ')) { continue; }' + #10 +
    '    $v = ' + Source + '[$n];' + #10 +
    '    if (is_bool($v)) { $k = 2; $v = $v ? ''1'' : ''0''; }' + #10 +
    '    elseif (is_int($v)) { $k = 3; }' + #10 +
    '    elseif (is_float($v)) { $k = 4; $v = var_export($v, true); }' + #10 +
    '    elseif ($v === null) { $k = 1; }' + #10 +
    '    else { $k = 5; $v = is_array($v) ? ''Array'' : (is_object($v) ? ''Object'' : $v); }' + #10 +
    '    $out .= $n . ''|'' . $k . ''|'' . base64_encode((string)$v) . "\n";' + #10 +
    '  }' + #10 +
    '  file_put_contents($file, $out);' + #10 +
    '}, ' + Literal(ValueFile) + ', [' + Names + ']);' + #10;
end;

function DecodeBase64(const Value: string): RawByteString;
{$IFDEF FPC}
begin
  Result := DecodeStringBase64(AnsiString(Value));
end;
{$ELSE}
var
  Bytes: TBytes;
begin
  Bytes := TNetEncoding.Base64.DecodeStringToBytes(Value);
  SetLength(Result, Length(Bytes));
  if Length(Bytes) > 0 then
    Move(Bytes[0], Result[1], Length(Bytes));
end;
{$ENDIF}

procedure ReadValues(const FileName: string; Context: TPhpRunContext);
var
  Lines: TStringList;
  Line, Name: string;
  I, Split, Kind: Integer;
begin
  Lines := TStringList.Create;
  try
    Lines.Text := string(AnsiString(ReadReport(FileName)));
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      Split := Pos('|', Line);
      Name := Copy(Line, 1, Split - 1);
      Kind := StrToIntDef(Copy(Line, Split + 1, 1), 0);
      if (Split > 1) and IsValidVariableName(Name) and
         (Kind >= Ord(skNull)) and (Kind <= Ord(skString)) then
        AddNamed(Context.Results, RawByteString(AnsiString(Name)),
          TPhpScalarKind(Kind), DecodeBase64(Copy(Line, Split + 3, MaxInt)));
    end;
  finally
    Lines.Free;
  end;
end;

function RunScriptFile(const Runtime: IPhpRuntime; const UserFile: string;
  Variables: TStrings; const Prelude: RawByteString; Context: TPhpRunContext;
  CollectErrors: Boolean): TPhpRunResult;
var
  ReportFile, BootFile, ValueFile: string;
  Extended: IPhpContextRuntime;
  Code: RawByteString;
  Collected: TPhpErrors;
  Error: TPhpError;
begin
  if Runtime = nil then
    raise EPhpEmbed.Create('No PHP runtime');
  BootFile := '';
  ReportFile := '';
  ValueFile := '';
  Code := Prelude;
  Extended := nil;
  try
    if Context <> nil then
    begin
      CheckNames(Context);
      Supports(Runtime, IPhpContextRuntime, Extended);
      Context.Results := nil;
      Context.Failure := '';
      Context.NativeConstants := (Extended <> nil) and Extended.NativeValues;
      Context.NativeVariables := Context.NativeConstants and Context.RegisterGlobals;
      if not Context.NativeVariables and (Length(Context.Wanted) > 0) then
        ValueFile := CreatePrivateFile('');
      Code := ContextPrelude(Context, ValueFile) + Prelude;
    end;
    if CollectErrors then
      ReportFile := CreatePrivateFile('');
    BootFile := CreatePrivateFile(
      BuildBootstrap(Variables, UserFile, ReportFile, Code));
    if Extended <> nil then
      Result := Extended.RunFileWith(BootFile, Context)
    else
      Result := Runtime.RunFile(BootFile);
    if CollectErrors then
    begin
      Collected := nil;
      Result.ErrorsCollected := ParseErrorReport(ReadReport(ReportFile), Collected);
      { what the runtime reported, such as a timeout, happened last }
      for Error in Result.Errors do
        AddPhpError(Collected, Error);
      Result.Errors := Collected;
      Result.Success := Result.Success and not HasFailure(Result.Errors);
    end;
    if ValueFile <> '' then
      ReadValues(ValueFile, Context);
  finally
    Remove(ReportFile);
    Remove(BootFile);
    Remove(ValueFile);
  end;
end;

function RunScript(const Runtime: IPhpRuntime; const Code: RawByteString;
  Variables: TStrings): TPhpRunResult;
var
  UserFile: string;
begin
  if Runtime = nil then
    raise EPhpEmbed.Create('No PHP runtime');
  if Length(Code) > MaxScriptBytes then
    raise EPhpEmbed.Create('Script is too large');
  UserFile := CreatePrivateFile(Code);
  try
    Result := RunScriptFile(Runtime, UserFile, Variables);
  finally
    Remove(UserFile);
  end;
end;

function CheckScript(const Runtime: IPhpRuntime; const Code: RawByteString): TPhpRunResult;
var
  FileName: string;
begin
  if Runtime = nil then
    raise EPhpEmbed.Create('No PHP runtime');
  if Length(Code) > MaxScriptBytes then
    raise EPhpEmbed.Create('Script is too large');
  FileName := CreatePrivateFile(Code);
  try
    Result := Runtime.CheckSyntax(FileName);
    Result.ErrorsCollected := not Result.Success and
      ParseLintOutput(Result.Output, Result.Errors);
    if Result.ErrorsCollected or Result.Success then
      Result.Output := '';
    Result.ErrorsCollected := Result.ErrorsCollected or Result.Success;
  finally
    DeleteFile(FileName);
  end;
end;

end.
