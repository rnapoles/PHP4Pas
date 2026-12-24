unit ScriptComponentTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Embed.Contracts,
  PhpExt.Embed.PhpRuntime, PhpExt.Components.Engine, PhpExt.Components.Script;

type
  TFakeRuntime = class(TInterfacedObject, IPhpRuntime)
    function RunFile(const FileName: string): TPhpRunResult;
    function CheckSyntax(const FileName: string): TPhpRunResult;
  end;

function TFakeRuntime.RunFile(const FileName: string): TPhpRunResult;
begin
  Result.Success := True;
  Result.Errors := nil;
  Result.Output := 'done';
end;

function TFakeRuntime.CheckSyntax(const FileName: string): TPhpRunResult;
begin
  Result.Success := False;
  Result.Errors := nil;
  Result.Output := 'syntax';
end;

procedure ReturnsRuntimeOutput;
var E: TPhpEngine; S: TPhpScript;
begin
  E := TPhpEngine.Create(nil);
  S := TPhpScript.Create(nil);
  try
    E.UseRuntime(TFakeRuntime.Create);
    S.Engine := E;
    S.Execute;
    CheckEquals(RawByteString('done'), S.RawOutput);
  finally
    S.Free;
    E.Free;
  end;
end;

procedure ForgetsFreedEngine;
var E: TPhpEngine; S: TPhpScript;
begin
  E := TPhpEngine.Create(nil);
  S := TPhpScript.Create(nil);
  try
    S.Engine := E;
    E.Free;
    Check(S.Engine = nil, 'dangling engine reference');
  finally
    S.Free;
  end;
end;

initialization
  Test('script component exposes runtime output', ReturnsRuntimeOutput);
  Test('script component forgets a freed engine', ForgetsFreedEngine);

end.
