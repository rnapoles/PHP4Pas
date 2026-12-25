/// PHP code for what a runtime cannot do with engine functions.
unit PhpExt.Embed.ContextScript;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Embed.Context;

procedure CheckNames(Context: TPhpRunContext);

/// Names must have passed CheckNames. ValueFile receives the variables.
function ContextPrelude(Context: TPhpRunContext; const ValueFile: string): RawByteString;

procedure ReadValues(const Report: RawByteString; Context: TPhpRunContext);

implementation

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  {$IFNDEF FPC}System.NetEncoding{$ELSE}base64{$ENDIF},
  PhpExt.Core.Signature, PhpExt.Embed.Script, PhpExt.Embed.ScalarText, PhpExt.Core.Types, PhpExt.Embed.EmbedError;

function ScalarCode(const Value: TPhpValue): RawByteString;
var
  Literal: RawByteString;
begin
  Literal := PhpStringLiteral(ScalarToText(Value));
  case Value.Kind of
    pvBool: Result := '(bool)(int)' + Literal;
    pvInt: Result := '(int)' + Literal;
    pvFloat:
      { PHP does not parse these words as numbers }
      if (ScalarToText(Value) = 'INF') or (ScalarToText(Value) = '-INF') or
         (ScalarToText(Value) = 'NAN') then
        Result := ScalarToText(Value)
      else
        Result := '(float)' + Literal;
    pvString: Result := Literal;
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
        ScalarCode(Context.Constants[I].Value) + ');' + #10;
  if Context.NativeVariables then
    Exit;
  for I := 0 to High(Context.Variables) do
    with Context.Variables[I] do
      if Assigned then
        if Context.RegisterGlobals then
          Result := Result + '$' + Name + ' = ' + ScalarCode(Context.Variables[I].Value) + ';' + #10
        else
          Result := Result + '$_GET[''' + Name + '''] = $_REQUEST[''' + Name +
            '''] = ' + ScalarCode(Context.Variables[I].Value) + ';' + #10;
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
    '}, ' + PhpStringLiteral(UTF8Encode(ValueFile)) + ', [' + Names + ']);' + #10;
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

procedure ReadValues(const Report: RawByteString; Context: TPhpRunContext);
var
  Lines: TStringList;
  Line, Name: string;
  I, Split, Kind: Integer;
begin
  Lines := TStringList.Create;
  try
    Lines.Text := string(AnsiString(Report));
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      Split := Pos('|', Line);
      Name := Copy(Line, 1, Split - 1);
      Kind := StrToIntDef(Copy(Line, Split + 1, 1), 0);
      if (Split > 1) and IsValidVariableName(Name) and
         (Kind >= Ord(pvNull) + 1) and (Kind <= Ord(pvString) + 1) then
        AddNamed(Context.Results, RawByteString(AnsiString(Name)),
          TextToScalar(TPhpValueKind(Kind - 1),
          DecodeBase64(Copy(Line, Split + 3, MaxInt))));
    end;
  finally
    Lines.Free;
  end;
end;

end.
