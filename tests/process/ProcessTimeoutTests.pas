unit ProcessTimeoutTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, ProcessFixture;

procedure StopsEndlessScript;
begin
  Check(not Run('<?php while (true) { sleep(1); }', 500).Success, 'must time out');
end;

initialization
  Test('an endless script is stopped after the timeout', StopsEndlessScript);

end.
