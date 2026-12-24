program run_thread_tests;

{ Usage: run_thread_tests <path to PHP embed library> }

{$I ../../src/PhpExt.inc}
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}

uses
  {$IFDEF FPC}{$IFDEF UNIX}cthreads,{$ENDIF}{$ENDIF}
  TestKit,
  ThreadEngineTests in 'ThreadEngineTests.pas';

begin
  if RunTests <> 0 then
    Halt(1);
end.
