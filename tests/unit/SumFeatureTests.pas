unit SumFeatureTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, FakeArguments, Sample.Sum;

procedure Sums;
begin
  CheckEquals(6, PasSum(ArrayArgs([1, 2, 3])).Int);
end;

initialization
  Test('pas_sum totals the array', Sums);

end.
