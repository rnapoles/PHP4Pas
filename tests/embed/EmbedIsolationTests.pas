unit EmbedIsolationTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, EmbedFixture;

procedure IsolatesRuns;
begin
  Run('<?php function once() {}');
  Check(Run('<?php function once() {}').Success, 'second declaration failed');
end;

initialization
  Test('each run starts from a clean request', IsolatesRuns);

end.
