unit EngineExitTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, EngineFixture;

procedure ReflectsExitStatus;
var I: Integer;
begin
  for I := 0 to High(Runtimes) do
  begin
    Check(Run(Runtimes[I], '<?php exit(0);').Success, 'exit(0) is success, engine ' + Chr(Ord('0') + I));
    Check(not Run(Runtimes[I], '<?php exit(3);').Success, 'exit(3) is failure, engine ' + Chr(Ord('0') + I));
  end;
end;

initialization
  Test('the exit status decides success', ReflectsExitStatus);

end.
