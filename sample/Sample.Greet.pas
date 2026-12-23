unit Sample.Greet;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types;

/// pas_greet(?string $name = null, bool $shout = false): string
function PasGreet(const Args: IArgumentList): TPhpValue;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};

const
  MaxNameBytes = 256;

function PasGreet(const Args: IArgumentList): TPhpValue;
var
  Name, Greeting: RawByteString;
  I: Integer;
begin
  if Args.IsNull(0) then
    Name := 'World'
  else
    Name := Args.AsString(0);
  if Length(Name) > MaxNameBytes then
    raise EPhpArgument.Create('Name is too long');
  { byte copy: no code page conversion of the caller's bytes }
  SetLength(Greeting, 7 + Length(Name) + 1);
  Move(PAnsiChar('Hello, ')^, Greeting[1], 7);
  if Length(Name) > 0 then
    Move(Name[1], Greeting[8], Length(Name));
  Greeting[Length(Greeting)] := '!';
  if Args.AsBool(1) then
    for I := 1 to Length(Greeting) do
      if Greeting[I] in ['a'..'z'] then
        Greeting[I] := AnsiChar(Ord(Greeting[I]) - 32);
  Result := TPhpValue.FromString(Greeting);
end;

end.
