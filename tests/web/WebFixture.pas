/// Runs one script for a request on every configured backend.
unit WebFixture;

{$I ../../src/PhpExt.inc}

interface

uses
  PhpExt.Components.Engine, PhpExt.Components.WebScript,
  PhpExt.Web.Request, PhpExt.Web.Response;

var
  Scripts: array of TPhpWebScript;

procedure CreateScripts(const Executable, LibraryPath: string);
procedure FreeScripts;
procedure Serve(Script: TPhpWebScript; const Code: string;
  Request: TPhpWebRequest; Response: TPhpWebResponse);
function HeaderStarting(Response: TPhpWebResponse; const Prefix: string): string;

implementation

procedure Add(const Path: string; Threaded: Boolean; TimeoutSeconds: Integer = 0);
var
  Engine: TPhpEngine;
  Script: TPhpWebScript;
begin
  Script := TPhpWebScript.Create(nil);
  Engine := TPhpEngine.Create(Script);
  Engine.LibraryPath := Path;
  Engine.Threaded := Threaded;
  Engine.TimeoutSeconds := TimeoutSeconds;
  Engine.Active := True;
  Script.Engine := Engine;
  SetLength(Scripts, Length(Scripts) + 1);
  Scripts[High(Scripts)] := Script;
end;

procedure CreateScripts(const Executable, LibraryPath: string);
begin
  Add(Executable, False);
  Add(Executable, False, 30); { a limit disables ini_set }
  if LibraryPath <> '' then
    Add(LibraryPath, True, 30);
end;

procedure FreeScripts;
var
  I: Integer;
begin
  for I := 0 to High(Scripts) do
    Scripts[I].Free;
  Scripts := nil;
end;

procedure Serve(Script: TPhpWebScript; const Code: string;
  Request: TPhpWebRequest; Response: TPhpWebResponse);
begin
  Script.Code.Text := '<?php ' + Code;
  Script.Execute(Request, Response);
end;

function HeaderStarting(Response: TPhpWebResponse; const Prefix: string): string;
var
  I: Integer;
begin
  for I := 0 to Response.Headers.Count - 1 do
    if Pos(Prefix, Response.Headers[I]) = 1 then
      Exit(Response.Headers[I]);
  Result := '';
end;

end.
