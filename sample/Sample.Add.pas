unit Sample.Add;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types;

/// pas_add(int $a, int $b): int
function PasAdd(const Args: IArgumentList): TPhpValue;

implementation

uses
  PhpExt.Core.SafeMath;

function PasAdd(const Args: IArgumentList): TPhpValue;
var
  Sum: Int64;
begin
  if not TryAddInt64(Args.AsInt(0), Args.AsInt(1), Sum) then
    raise EPhpArgument.Create('Integer overflow');
  Result := TPhpValue.FromInt(Sum);
end;

end.
