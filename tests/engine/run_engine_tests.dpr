program run_engine_tests;

{ Usage: run_engine_tests <libphp.so | php8.dll | php8ts.dll> }

{$I ../../src/PhpExt.inc}
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  TestKit,
  EngineFixture in 'EngineFixture.pas',
  ZendTryTests in 'ZendTryTests.pas',
  EngineOutputTests in 'EngineOutputTests.pas',
  EngineVariableTests in 'EngineVariableTests.pas',
  EngineFailureTests in 'EngineFailureTests.pas',
  EngineExitTests in 'EngineExitTests.pas',
  EngineSyntaxTests in 'EngineSyntaxTests.pas';

var
  Failed: Integer;
begin
  CreateRuntimes(ParamStr(1));
  Failed := RunTests;
  Runtimes := nil;
  if Failed <> 0 then
    Halt(1);
end.
