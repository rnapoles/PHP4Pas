unit Sample.Sum;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types;

/// pas_sum(array $numbers): int
function PasSum(const Args: IArgumentList): TPhpValue;

implementation

uses
  PhpExt.Core.SafeMath;

function PasSum(const Args: IArgumentList): TPhpValue;
var
  Item, Total, Next: Int64;
begin
  Total := 0;
  for Item in Args.AsIntArray(0) do
  begin
    if not TryAddInt64(Total, Item, Next) then
      raise EPhpArgument.Create('Integer overflow');
    Total := Next;
  end;
  Result := TPhpValue.FromInt(Total);
end;

end.
