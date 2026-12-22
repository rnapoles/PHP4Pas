unit EmbedOutputTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, EmbedFixture;

procedure CapturesOutput;
begin
  CheckEquals(RawByteString('a'#0'b'), Run('<?php echo "a\0b";').Output);
end;

initialization
  Test('embedded script output is captured, NUL bytes included', CapturesOutput);

end.
