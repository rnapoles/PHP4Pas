program run_embed_tests;

{ Usage: run_embed_tests <path to PHP embed library> }

{$I ../../src/PhpExt.inc}
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  TestKit,
  PhpExt.Embed.Runtime,
  EmbedFixture in 'EmbedFixture.pas',
  EmbedOutputTests in 'EmbedOutputTests.pas',
  EmbedVariableTests in 'EmbedVariableTests.pas',
  EmbedFatalTests in 'EmbedFatalTests.pas',
  EmbedIsolationTests in 'EmbedIsolationTests.pas';

var
  Failed: Integer;
begin
  Runtime := TEmbeddedPhp.Create(ParamStr(1));
  Failed := RunTests;
  Runtime := nil;
  if Failed <> 0 then
    Halt(1);
  Writeln('== Ok ==');
end.
