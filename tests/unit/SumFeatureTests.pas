unit SumFeatureTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, TestArguments, PhpExt.Core.Types, Sample.Sum;

procedure Sums;
begin
  CheckEquals(6, PasSum(Args([IntList([1, 2, 3])])).Int);
end;

initialization
  Test('pas_sum totals the array', Sums);

end.
