/// Runs source text with host variables. Values travel base64 encoded, so they
/// can never be interpreted as PHP code.
unit PhpExt.Embed.Script;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Contracts;

const
  MaxScriptBytes = 8 * 1024 * 1024;

function IsValidVariableName(const Name: string): Boolean;

/// Variables holds name=value lines. UserFile is the script to require.
function BuildBootstrap(Variables: TStrings; const UserFile: string): RawByteString;

/// Code is a complete PHP script, including its opening tag.
function RunScript(const Runtime: IPhpRuntime; const Code: RawByteString;
  Variables: TStrings): TPhpRunResult;

/// Syntax check of a complete PHP script; nothing is executed.
function CheckScript(const Runtime: IPhpRuntime; const Code: RawByteString): TPhpRunResult;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  {$IFNDEF FPC}System.NetEncoding{$ELSE}base64{$ENDIF},
  PhpExt.Core.Signature, PhpExt.Embed.TempFile;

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

function Literal(const Text: string): RawByteString;
begin
  Result := 'base64_decode(''' + EncodeBase64(UTF8Encode(Text)) + ''')';
end;

function IsValidVariableName(const Name: string): Boolean;
begin
  Result := IsValidPhpIdentifier(RawByteString(AnsiString(Name))) and
    (Name[1] <> '_') and (Name <> 'this') and (Name <> 'GLOBALS');
end;

function BuildBootstrap(Variables: TStrings; const UserFile: string): RawByteString;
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
  Result := Result + 'require ' + Literal(UserFile) + ';' + #10;
end;

function RunScript(const Runtime: IPhpRuntime; const Code: RawByteString;
  Variables: TStrings): TPhpRunResult;
var
  UserFile, BootFile: string;
begin
  if Runtime = nil then
    raise EPhpEmbed.Create('No PHP runtime');
  if Length(Code) > MaxScriptBytes then
    raise EPhpEmbed.Create('Script is too large');
  BootFile := '';
  UserFile := CreatePrivateFile(Code);
  try
    BootFile := CreatePrivateFile(BuildBootstrap(Variables, UserFile));
    Result := Runtime.RunFile(BootFile);
  finally
    DeleteFile(UserFile);
    if BootFile <> '' then
      DeleteFile(BootFile);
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
  finally
    DeleteFile(FileName);
  end;
end;

end.
