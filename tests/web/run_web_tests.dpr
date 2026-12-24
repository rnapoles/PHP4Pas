program run_web_tests;

{ Usage: run_web_tests <php executable> [libphp.so | php8.dll | php8ts.dll] }

{$I ../../src/PhpExt.inc}
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  TestKit,
  WebFixture in 'WebFixture.pas',
  WebRequestTests in 'WebRequestTests.pas',
  WebResponseTests in 'WebResponseTests.pas',
  WebSessionTests in 'WebSessionTests.pas';

var
  Failed: Integer;
begin
  CreateScripts(ParamStr(1), ParamStr(2));
  Failed := RunTests;
  FreeScripts;
  if Failed <> 0 then
    Halt(1);
end.
