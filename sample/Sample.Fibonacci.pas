unit Sample.Fibonacci;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types;

/// pas_fibonacci(int $count): array  (count in 0..93)
function PasFibonacci(const Args: IArgumentList): TPhpValue;

implementation

const
  MaxTerms = 93; // F(93) does not fit in Int64; terms are F(0)..F(92)

function PasFibonacci(const Args: IArgumentList): TPhpValue;
var
  Count: Int64;
  Items: TInt64Array;
  I: Integer;
begin
  Count := Args.AsInt(0);
  if (Count < 0) or (Count > MaxTerms) then
    raise EPhpArgument.Create('Count must be between 0 and 93');
  SetLength(Items, Integer(Count));
  for I := 0 to High(Items) do
    if I < 2 then
      Items[I] := I
    else
      Items[I] := Items[I - 1] + Items[I - 2];
  Result := TPhpValue.FromIntArray(Items);
end;

end.
