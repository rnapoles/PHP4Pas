/// Runs code through every engine class and method the PHP build offers.
unit EngineFixture;

{$I ../../src/PhpExt.inc}

interface

uses
  PhpExt.Embed.Contracts,
  PhpExt.Embed.PhpRuntime;

type
  TRuntimes = array of IPhpRuntime;

var
  Runtimes: TRuntimes; { one configured engine per method }

procedure CreateRuntimes(const LibraryPath: string);
function Run(const Runtime: IPhpRuntime; const Code: RawByteString): TPhpRunResult;

implementation

uses
  PhpExt.Embed.Script, PhpExt.Engine.Script, PhpExt.Engine.Eval;

procedure Add(const Runtime: IPhpRuntime);
begin
  SetLength(Runtimes, Length(Runtimes) + 1);
  Runtimes[High(Runtimes)] := Runtime;
end;

procedure CreateRuntimes(const LibraryPath: string);
var
  ScriptMethod: TScriptMethod;
  EvalMethod: TEvalMethod;
  Script: TPhpScriptEngine;
  Eval: TPhpEvalEngine;
begin
  for ScriptMethod := Low(TScriptMethod) to High(TScriptMethod) do
  begin
    Script := TPhpScriptEngine.Create(LibraryPath);
    if Script.Supports(ScriptMethod) then
    begin
      Script.Method := ScriptMethod;
      Add(Script);
    end
    else
    begin
      WriteLn('SKIP php_execute_script_ex (needs PHP 8.4)');
      Script.Free;
    end;
  end;
  for EvalMethod := Low(TEvalMethod) to High(TEvalMethod) do
  begin
    Eval := TPhpEvalEngine.Create(LibraryPath);
    Eval.Method := EvalMethod;
    Add(Eval);
  end;
end;

function Run(const Runtime: IPhpRuntime; const Code: RawByteString): TPhpRunResult;
begin
  Result := RunScript(Runtime, Code, nil);
end;

end.
