unit Sample.Fibonacci;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types,
  PhpExt.Core.ArgumentList;

/// pas_fibonacci(int $count): array  (count in 0..93)
function PasFibonacci(const Args: IArgumentList): TPhpValue;

implementation

uses
  PhpExt.Core.Arrays,
  PhpExt.Core.ArgumentError, PhpExt.Core.PhpArray;

const
  MaxTerms = 93; // F(93) does not fit in Int64; terms are F(0)..F(92)

function PasFibonacci(const Args: IArgumentList): TPhpValue;
var
  Count: Int64;
  Items: IPhpArray;
  Previous, Current, Next: Int64;
  I: Integer;
begin
  Count := Args.AsInt(0);
  if (Count < 0) or (Count > MaxTerms) then
    raise EPhpArgument.Create('Count must be between 0 and 93');
  Items := NewPhpArray;
  Previous := 0;
  Current := 1;
  for I := 0 to Integer(Count) - 1 do
  begin
    Items.Append(TPhpValue.FromInt(Previous));
    { the term after the last one may not fit, so it is never computed }
    if I < MaxTerms - 2 then
      Next := Previous + Current
    else
      Next := 0;
    Previous := Current;
    Current := Next;
  end;
  Result := ArrayValue(Items);
end;

end.
