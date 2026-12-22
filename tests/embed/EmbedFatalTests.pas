unit EmbedFatalTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, EmbedFixture;

procedure ReportsFatal;
begin
  Check(not Run('<?php undefined_function();').Success, 'must report failure');
end;

procedure RecoversAfterMemoryFatal;
begin
  Check(not Run('<?php ini_set("memory_limit","8M"); str_repeat("a", 100000000);').Success, 'must fail');
  CheckEquals(RawByteString('ok'), Run('<?php echo "ok";').Output);
end;

initialization
  Test('a fatal script error is reported', ReportsFatal);
  Test('the engine survives a memory limit error', RecoversAfterMemoryFatal);

end.
