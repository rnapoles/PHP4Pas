unit Sample.Swap;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types,
  PhpExt.Core.ArgumentList;

/// pas_swap(mixed &$a, mixed &$b): void
function PasSwap(const Args: IArgumentList): TPhpValue;

implementation

function PasSwap(const Args: IArgumentList): TPhpValue;
begin
  Args.SetRef(0, Args.Value(1));
  Args.SetRef(1, Args.Value(0));
  Result := TPhpValue.Null;
end;

end.
