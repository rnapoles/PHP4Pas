/// Runs source text with host variables. Values travel base64 encoded, so they
/// can never be interpreted as PHP code.
unit PhpExt.Embed.Script;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Contracts,
  PhpExt.Embed.PhpRuntime,
  PhpExt.Embed.Context, PhpExt.Embed.ContextRuntime;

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
  PhpExt.Embed.Collector, PhpExt.Embed.ContextScript,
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
    Result := '';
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
      ReadValues(ReadReport(ValueFile), Context);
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
