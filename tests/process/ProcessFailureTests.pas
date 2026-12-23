unit ProcessFailureTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, ProcessFixture;

procedure ReportsFatal;
begin
  Check(not Run('<?php missing();').Success, 'must fail');
end;

initialization
  Test('a fatal script error is reported', ReportsFatal);

end.
