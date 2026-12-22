unit FibonacciFeatureTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, FakeArguments, PhpExt.Core.Types, Sample.Fibonacci;

procedure LargestTerm;
var V: TPhpValue;
begin
  V := PasFibonacci(IntArgs([93]));
  CheckEquals(7540113804746346429, V.Items[92]);
end;

procedure TooMany;
begin
  PasFibonacci(IntArgs([94]));
end;

procedure RejectsLargeCount;
begin
  CheckRaises(TooMany, EPhpArgument);
end;

initialization
  Test('pas_fibonacci reaches F(92) without overflow', LargestTerm);
  Test('pas_fibonacci rejects a count above 93', RejectsLargeCount);

end.
