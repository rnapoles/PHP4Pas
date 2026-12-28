/// TPhpScript.AddLibrary: PHP calls functions written in Pascal.
/// Build with PHP80 ... PHP86 to match the PHP library.
/// Usage: librarydemo [path to the PHP embed library] [script.php]
/// Without a library path, PHP_LIB_PATH and PATH are searched.
program librarydemo;

{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}

{$I ../../src/PhpExt.inc}

{$IFDEF FPC}{$HINTS OFF}{$ENDIF} { units listed only for the IDE project are not hints worth showing }
uses
  {$IFDEF FPC}{$IFDEF UNIX}cthreads,{$ENDIF}{$ENDIF}
  {$IFNDEF FPC}System.Classes, System.SysUtils,{$ELSE}Classes, SysUtils,{$ENDIF}
  PhpExt.Components.Engine, PhpExt.Components.Script,
  PhpExt.Components.PhpLibrary,
  LibraryHandlers in 'LibraryHandlers.pas',
  LibraryFactory in 'LibraryFactory.pas';

const
  DefaultCode =
    '<?php' + #10 +
    'echo test01("Pascal"), PHP_EOL;' + #10 +
    'echo test02("ab", 3), PHP_EOL;' + #10 +
    'try { test02("x", -1); }' + #10 +
    'catch (Throwable $e) { echo "Caught: ", $e->getMessage(), PHP_EOL; }';

procedure Run(const LibraryPath, ScriptFile: string);
var
  Owner: TComponent;
  Handlers: TLibraryHandlers;
  Engine: TPhpEngine;
  Script: TPhpScript;
begin
  Handlers := TLibraryHandlers.Create;
  Owner := TComponent.Create(nil); { frees the components, also on errors }
  try
    Engine := TPhpEngine.Create(Owner);
    Engine.LibraryPath := LibraryPath;
    Engine.SearchLibraryPath := LibraryPath = '';
    Engine.Backend := pbScript; { libraries need PHP inside this process }

    Script := TPhpScript.Create(Owner);
    Script.Engine := Engine;
    { add every library before the engine is active: PHP starts only once }
    Script.AddLibrary(CreateSampleLibrary(Owner, Handlers));
    Engine.Active := True;

    if ScriptFile <> '' then
      Script.Execute(AnsiString(ScriptFile))
    else
      Script.RunCode(DefaultCode);
    Write(Script.Output);
    if not Script.Succeeded then
      ExitCode := 1;
  finally
    Owner.Free;
    Handlers.Free;
  end;
end;

begin
  try
    Run(ParamStr(1), ParamStr(2));
  except
    on E: Exception do
    begin
      WriteLn(E.ClassName, ': ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
