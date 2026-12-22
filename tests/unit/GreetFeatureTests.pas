unit GreetFeatureTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, FakeArguments, Sample.Greet;

procedure Greets;
begin
  CheckEquals(RawByteString('Hello, Ana!'), PasGreet(StringArgs('Ana')).Str);
end;

initialization
  Test('pas_greet greets by name', Greets);

end.
