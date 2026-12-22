unit Sample.Greet;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types;

/// pas_greet(string $name): string
function PasGreet(const Args: IArgumentList): TPhpValue;

implementation

const
  MaxNameBytes = 256;

function PasGreet(const Args: IArgumentList): TPhpValue;
var
  Name, Greeting: RawByteString;
begin
  Name := Args.AsString(0);
  if Length(Name) > MaxNameBytes then
    raise EPhpArgument.Create('Name is too long');
  Greeting := 'Hello, ';
  { byte concatenation: no code page conversion of the caller's bytes }
  SetLength(Greeting, 7 + Length(Name) + 1);
  if Length(Name) > 0 then
    Move(Name[1], Greeting[8], Length(Name));
  Greeting[Length(Greeting)] := '!';
  Result := TPhpValue.FromString(Greeting);
end;

end.
