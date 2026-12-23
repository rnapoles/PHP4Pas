unit AverageFeatureTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, TestArguments, PhpExt.Core.Types, Sample.Average;

procedure Averages;
begin
  Check(PasAverage(Args([IntList([1, 2])])).Float = 1.5, 'wrong average');
end;

procedure EmptyIsNull;
begin
  Check(PasAverage(Args([IntList([])])).Kind = pvNull, 'expected null');
end;

initialization
  Test('pas_average returns the mean', Averages);
  Test('pas_average returns null for an empty array', EmptyIsNull);

end.
