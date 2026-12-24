/// Failures inside application callbacks.
unit HostErrorTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, HostFixture;

procedure ExceptionReachesScript;
begin
  CheckEquals(RawByteString('application says no'),
    Run('<?php try { app_fail(); } catch (Exception $e) { echo $e->getMessage(); }').Output);
end;

procedure RefusesReentry;
begin
  CheckEquals(RawByteString('1'), Run('<?php echo (int) app_reenter();').Output);
end;

initialization
  Test('an application exception becomes a PHP exception', ExceptionReachesScript);
  Test('a callback cannot start another script', RefusesReentry);

end.
