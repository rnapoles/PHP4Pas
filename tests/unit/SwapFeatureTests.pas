unit SwapFeatureTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Core.Types, PhpExt.Core.Signature, PhpExt.Core.Arguments, Sample.Swap,
  PhpExt.Core.ArgumentList;

procedure Swaps;
var S: TPhpSignature; A: IArgumentList; V: TPhpValue;
begin
  S := TPhpSignature.Create('f', [Param('a', ptMixed).AsByRef,
    Param('b', ptMixed).AsByRef], ptVoid);
  try
    A := BindArguments(S, [TPhpValue.FromInt(1), TPhpValue.FromInt(2)], [True, True]);
  finally
    S.Free;
  end;
  PasSwap(A);
  Check(A.TryGetRef(0, V), 'not assigned');
  CheckEquals(2, V.Int);
end;

initialization
  Test('pas_swap assigns both references', Swaps);

end.
