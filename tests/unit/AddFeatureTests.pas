unit AddFeatureTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, TestArguments, PhpExt.Core.Types, Sample.Add,
  PhpExt.Core.ArgumentError;

procedure Adds;
begin
  CheckEquals(5, PasAdd(Args([TPhpValue.FromInt(2), TPhpValue.FromInt(3)])).Int);
end;

procedure Overflowing;
begin
  PasAdd(Args([TPhpValue.FromInt(High(Int64)), TPhpValue.FromInt(1)]));
end;

procedure ReportsOverflow;
begin
  CheckRaises(Overflowing, EPhpArgument);
end;

initialization
  Test('pas_add adds two integers', Adds);
  Test('pas_add reports overflow', ReportsOverflow);

end.
