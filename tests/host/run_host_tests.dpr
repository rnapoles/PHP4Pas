program run_host_tests;

{ Usage: run_host_tests <libphp.so | php8.dll | php8ts.dll> }

{$I ../../src/PhpExt.inc}
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}

{$IFDEF FPC}{$HINTS OFF}{$ENDIF} { units listed only for the IDE project are not hints worth showing }
uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  TestKit,
  TestApplication in 'TestApplication.pas',
  CountingLifecycle in 'CountingLifecycle.pas',
  HostFixture in 'HostFixture.pas',
  CallableKeeper in 'CallableKeeper.pas',
  HostCallableTests in 'HostCallableTests.pas',
  HostFunctionTests in 'HostFunctionTests.pas',
  HostClassTests in 'HostClassTests.pas',
  HostErrorTests in 'HostErrorTests.pas',
  HostHookTests in 'HostHookTests.pas',
  HostInfoTests in 'HostInfoTests.pas';

var
  Failed: Integer;
begin
  StartHost(ParamStr(1));
  Failed := RunTests;
  Runtime := nil;
  if Failed <> 0 then
    Halt(1);
end.
