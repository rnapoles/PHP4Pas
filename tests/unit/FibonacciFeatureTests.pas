unit FibonacciFeatureTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, TestArguments, PhpExt.Core.Types, Sample.Fibonacci,
  PhpExt.Core.ArgumentError, PhpExt.Core.PhpArray;

procedure LargestTerm;
var V: TPhpValue;
begin
  V := PasFibonacci(Args([TPhpValue.FromInt(93)]));
  CheckEquals(7540113804746346429, ArrayOf(V).Value(92).Int);
end;

procedure TooMany;
begin
  PasFibonacci(Args([TPhpValue.FromInt(94)]));
end;

procedure RejectsLargeCount;
begin
  CheckRaises(TooMany, EPhpArgument);
end;

initialization
  Test('pas_fibonacci reaches F(92) without overflow', LargestTerm);
  Test('pas_fibonacci rejects a count above 93', RejectsLargeCount);

end.
