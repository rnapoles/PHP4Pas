unit ProcessOutputTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, ProcessFixture;

procedure CapturesBytes;
begin
  CheckEquals(RawByteString('a'#0'b'), Run('<?php echo "a\0b";').Output);
end;

procedure CapturesLargeOutput;
begin
  CheckEquals(1000000, Length(Run('<?php echo str_repeat("x", 1000000);').Output));
end;

initialization
  Test('process output keeps NUL bytes', CapturesBytes);
  Test('process output larger than the pipe buffer is complete', CapturesLargeOutput);

end.
