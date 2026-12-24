unit Sample.Greet;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types, PhpExt.Core.Settings,
  PhpExt.Core.ArgumentList;

/// Without a reader the defaults apply.
procedure UseSettings(const Reader: ISettingsReader);

/// pas_greet(?string $name = null, bool $shout = false): string
function PasGreet(const Args: IArgumentList): TPhpValue;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  Sample.Configuration,
  PhpExt.Core.ArgumentError;



const
  { upper bounds that php.ini cannot raise }
  MaxNameBytes = 4096;
  MaxGreetingBytes = 64;

var
  GSettings: ISettingsReader = nil;

procedure UseSettings(const Reader: ISettingsReader);
begin
  GSettings := Reader;
end;

function ReadText(const Name, Fallback: RawByteString): RawByteString;
begin
  if (GSettings = nil) or not GSettings.TryRead(Name, Result) then
    Result := Fallback;
end;

function NameLimit: Int64;
begin
  if not TryParseQuantity(ReadText(SettingMaxName, DefaultMaxName), Result) or
     (Result < 0) or (Result > MaxNameBytes) then
    Result := 256;
end;

function PasGreet(const Args: IArgumentList): TPhpValue;
var
  Name, Greeting, Opening: RawByteString;
  I: Integer;
begin
  if Args.IsNull(0) then
    Name := 'World'
  else
    Name := Args.AsString(0);
  if Length(Name) > NameLimit then
    raise EPhpArgument.Create('Name is too long');
  Opening := ReadText(SettingGreeting, DefaultGreeting);
  if Length(Opening) > MaxGreetingBytes then
    raise EPhpArgument.Create('The configured greeting is too long');
  { byte copy: no code page conversion of the caller's bytes }
  Greeting := '';
  SetLength(Greeting, Length(Opening) + 2 + Length(Name) + 1);
  if Length(Opening) > 0 then
    Move(Opening[1], Greeting[1], Length(Opening));
  Greeting[Length(Opening) + 1] := ',';
  Greeting[Length(Opening) + 2] := ' ';
  if Length(Name) > 0 then
    Move(Name[1], Greeting[Length(Opening) + 3], Length(Name));
  Greeting[Length(Greeting)] := '!';
  if Args.AsBool(1) then
    for I := 1 to Length(Greeting) do
      if Greeting[I] in ['a'..'z'] then
        Greeting[I] := AnsiChar(Ord(Greeting[I]) - 32);
  Result := TPhpValue.FromString(Greeting);
end;

end.
