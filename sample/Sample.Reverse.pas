unit Sample.Reverse;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types,
  PhpExt.Core.ArgumentList;

/// pas_reverse(string $text): string  (byte-wise, binary safe)
function PasReverse(const Args: IArgumentList): TPhpValue;

implementation

function PasReverse(const Args: IArgumentList): TPhpValue;
var
  Source, Target: RawByteString;
  I: Integer;
begin
  Source := Args.AsString(0);
  Target := '';
  SetLength(Target, Length(Source));
  for I := 1 to Length(Source) do
    Target[I] := Source[Length(Source) - I + 1];
  Result := TPhpValue.FromString(Target);
end;

end.
