unit GreetFeatureTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, TestArguments, PhpExt.Core.Types, Sample.Greet;

procedure Greets;
begin
  CheckEquals(RawByteString('Hello, Ana!'), PasGreet(Args([TPhpValue.FromString('Ana'), TPhpValue.FromBool(False)])).Str);
end;

initialization
  Test('pas_greet greets by name', Greets);

end.
