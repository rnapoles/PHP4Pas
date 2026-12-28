program run_process_tests;

{ Usage: run_process_tests <path to php or php.exe> }

{$I ../../src/PhpExt.inc}
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}

{$IFDEF FPC}{$HINTS OFF}{$ENDIF} { units listed only for the IDE project are not hints worth showing }
uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  TestKit,
  ProcessFixture in 'ProcessFixture.pas',
  ProcessSettingsTests in 'ProcessSettingsTests.pas',
  ProcessOutputTests in 'ProcessOutputTests.pas',
  ProcessFailureTests in 'ProcessFailureTests.pas',
  ProcessTimeoutTests in 'ProcessTimeoutTests.pas';

begin
  if RunTests <> 0 then
    Halt(1);
end.
