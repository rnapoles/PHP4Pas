program demo1;

{ Usage: demo1 <path to PHP embed library>}

{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}

{$I ../../src/PhpExt.inc}

uses
  {$IFDEF FPC}
    {$IFDEF UNIX}cthreads,{$ENDIF}
  {$ENDIF}
  {$IFNDEF FPC}System.Classes,
  {$ELSE}Classes,{$ENDIF}
  {$IFNDEF FPC}System.SysUtils,
  {$ELSE}SysUtils,{$ENDIF}
  PhpExt.Components.Engine, PhpExt.Components.Script;

var
  Engine: TPhpEngine;
  FScript: TPhpScript;
  LibraryPath: string;
  Code: TStringList;
begin
  try
    LibraryPath := ParamStr(1);
    Code := TStringList.Create;
    Code.Add('<?php echo "Hello from PHP ", PHP_VERSION, ", $tool";');

    Engine := TPhpEngine.Create(nil);
    Engine.LibraryPath := LibraryPath;
    Engine.Active := True;

    FScript := TPhpScript.Create(nil);
    FScript.Engine := Engine;
    FScript.Variables.AddRawString({$IFDEF FPC}'tool=Lazarus'{$ELSE}'tool=Delphi'{$ENDIF});
    FScript.Code.Assign(Code);
    FScript.Execute;
    Writeln(FScript.Output);
  except
    on E: Exception do
    begin
      WriteLn(E.ClassName + ': ' + E.Message);
      raise; // Re-raises the current exception up the call stack
    end;
  end;
end.
