unit ReverseFeatureTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, TestArguments, PhpExt.Core.Types, Sample.Reverse;

procedure ReversesBinaryData;
begin
  CheckEquals(RawByteString('c'#0'a'), PasReverse(Args([TPhpValue.FromString('a'#0'c')])).Str);
end;

initialization
  Test('pas_reverse keeps NUL bytes', ReversesBinaryData);

end.
