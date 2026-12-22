unit ReverseFeatureTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, FakeArguments, Sample.Reverse;

procedure ReversesBinaryData;
begin
  CheckEquals(RawByteString('c'#0'a'), PasReverse(StringArgs('a'#0'c')).Str);
end;

initialization
  Test('pas_reverse keeps NUL bytes', ReversesBinaryData);

end.
