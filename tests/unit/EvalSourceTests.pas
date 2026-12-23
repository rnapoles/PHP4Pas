unit EvalSourceTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Engine.Source;

procedure DropsOpeningTag;
begin
  CheckEquals(RawByteString(' echo 1;'), ToEvalSource('<?php echo 1;'));
end;

procedure LeavesPhpModeForText;
begin
  CheckEquals(RawByteString('?><p>'), ToEvalSource('<p>'));
end;

initialization
  Test('eval source drops the opening tag', DropsOpeningTag);
  Test('eval source handles leading text', LeavesPhpModeForText);

end.
