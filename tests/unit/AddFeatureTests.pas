unit AddFeatureTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, FakeArguments, PhpExt.Core.Types, Sample.Add;

procedure Adds;
begin
  CheckEquals(5, PasAdd(IntArgs([2, 3])).Int);
end;

procedure Overflowing;
begin
  PasAdd(IntArgs([High(Int64), 1]));
end;

procedure ReportsOverflow;
begin
  CheckRaises(Overflowing, EPhpArgument);
end;

initialization
  Test('pas_add adds two integers', Adds);
  Test('pas_add reports overflow', ReportsOverflow);

end.
