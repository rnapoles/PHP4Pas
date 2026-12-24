unit Sample.Sum;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types,
  PhpExt.Core.ArgumentList;

/// pas_sum(array $numbers): int
function PasSum(const Args: IArgumentList): TPhpValue;

implementation

uses
  PhpExt.Core.SafeMath,
  PhpExt.Core.ArgumentError, PhpExt.Core.PhpArray;

function PasSum(const Args: IArgumentList): TPhpValue;
var
  Total, Next: Int64;
  Numbers: IPhpArray;
  I: Integer;
begin
  Total := 0;
  Numbers := Args.AsArray(0);
  for I := 0 to Numbers.Count - 1 do
  begin
    if Numbers.Value(I).Kind <> pvInt then
      raise EPhpArgument.Create('The array must contain only int');
    if not TryAddInt64(Total, Numbers.Value(I).Int, Next) then
      raise EPhpArgument.Create('Integer overflow');
    Total := Next;
  end;
  Result := TPhpValue.FromInt(Total);
end;

end.
