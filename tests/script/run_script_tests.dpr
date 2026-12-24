/// TPhpScript and TPhpEngine against a real PHP. PHP starts once per process,
/// so all in-process tests share one engine.
/// Usage: run_script_tests [libphp-or-empty] [php-executable]
program run_script_tests;

{$I ../../src/PhpExt.inc}
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}

uses
  {$IFDEF FPC}{$IFDEF UNIX}cthreads,{$ENDIF}{$ENDIF}
  TestKit,
  ScriptSettingsTests in 'ScriptSettingsTests.pas';

begin
  RegisterScriptTests(ParamStr(1), ParamStr(2));
  if RunTests <> 0 then
    Halt(1);
end.
