/// One engine with application functions, shared by the host tests.
unit HostFixture;

{$I ../../src/PhpExt.inc}

interface

uses
  PhpExt.Embed.Contracts, PhpExt.Embed.PhpRuntime, TestApplication,
  CountingLifecycle;

var
  Runtime: IPhpRuntime;
  Application: TTestApplication;
  Hooks: TCountingLifecycle;

procedure StartHost(const LibraryPath: string);
function Run(const Code: RawByteString): TPhpRunResult;

implementation

uses
  PhpExt.Core.Signature, PhpExt.Core.ClassDefinition,
  PhpExt.Embed.Script, PhpExt.Embed.HostExtension, PhpExt.Engine.Script,
  CallableKeeper;

var
  GKeeper: TCallableKeeper;

procedure Reentry;
begin
  Run('<?php echo 1;');
end;

procedure Declare(Extension: THostExtension);
var
  Window: TClassDefinition;
begin
  GKeeper := TCallableKeeper.Create; { freed with the unit }
  with Extension.Definition.Functions do
  begin
    AddEvent('app_keep', [Param('callback', ptCallable)], ptVoid, GKeeper.Keep);
    AddEvent('app_call_kept', [], ptMixed, GKeeper.CallKept);
    AddEvent('app_title', [], ptString, Application.GetTitle);
    AddEvent('app_set_title', [Param('title', ptString)], ptVoid, Application.SetTitle);
    AddEvent('app_fail', [], ptVoid, Application.Fail);
    AddEvent('app_reenter', [], ptBool, Application.Reenter);
  end;
  Window := Extension.Definition.Classes.Add('AppWindow');
  Window.AddEventMethod('title', [], ptString, Application.Greet);
  Extension.Definition.Lifecycle := Hooks;
end;

procedure StartHost(const LibraryPath: string);
var
  Extension: THostExtension;
begin
  Application := TTestApplication.Create;
  Application.OnReenter := Reentry;
  Hooks := TCountingLifecycle.Create;
  Extension := THostExtension.Create;
  Declare(Extension);
  Runtime := TPhpScriptEngine.Create(LibraryPath, nil, Extension);
end;

function Run(const Code: RawByteString): TPhpRunResult;
begin
  Result := RunScript(Runtime, Code, nil);
end;

finalization
  GKeeper.Free;

end.
