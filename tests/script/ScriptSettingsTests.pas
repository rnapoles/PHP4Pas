/// Variables, constants, libraries and settings of TPhpScript.
unit ScriptSettingsTests;

{$I ../../src/PhpExt.inc}

interface

/// An empty LibraryPath lets the engine search PHP_LIB_PATH and PATH.
procedure RegisterScriptTests(const LibraryPath, Executable: string);

implementation

uses
  {$IFNDEF FPC}System.SysUtils, System.Variants, System.Classes{$ELSE}SysUtils, Variants, Classes{$ENDIF},
  TestKit, ScriptHandlers, TestTarget, PhpExt.Core.Types, PhpExt.Components.ObjectMethods, PhpExt.Core.Signature, PhpExt.Components.Engine, PhpExt.Components.Script,
  PhpExt.Components.PhpLibrary, PhpExt.Components.PhpFunction,
  PhpExt.Components.FunctionParam, PhpExt.Components.Options,
  PhpExt.Components.Variables, PhpExt.Components.Constants,
  PhpExt.Components.ScriptErrors;

var
  Handlers: THandlers;
  Engine, Child: TPhpEngine;
  Script, ChildScript: TPhpScript;
  Lib: TPHPLibrary;
  LibraryFile, ExecutableFile: string;

procedure Same(const Expected: string; const Actual: AnsiString);
begin
  Check(Expected = string(Actual), 'expected "' + Expected + '", got "' +
    string(Actual) + '"');
end;

procedure StartInProcess;
var
  Func: TPHPFunction;
begin
  if Script <> nil then
    Exit;
  Engine := TPhpEngine.Create(nil);
  Engine.LibraryPath := LibraryFile;
  Engine.SearchLibraryPath := LibraryFile = '';
  Engine.Backend := pbScript;
  Engine.Options.MemoryLimit := '96M';
  Script := TPhpScript.Create(nil);
  Script.Engine := Engine;
  Script.OnEngineStartup := Handlers.Startup;
  Script.OnScriptError := Handlers.ScriptError;
  Script.OnLogMessage := Handlers.LogMessage;

  Lib := TPHPLibrary.Create(nil);
  Lib.LibraryName := 'Test';
  Func := Lib.Functions.Add;
  Func.FunctionName := 'test02';
  Func.Parameters.Add.Name := 'param1';
  with Func.Parameters.Add do
  begin
    Name := 'param2';
    ParamType := tpInteger;
  end;
  Check(Func.Parameters[0].ParamType = ptString, 'default parameter type');
  Func.OnExecute := Handlers.Join;
  Func := Lib.Functions.Add;
  Func.FunctionName := 'typed_join';
  Func.StrictTypes := True;
  Func.ReturnType := ptString;
  with Func.Parameters.Add do
  begin
    Name := 'number';
    ParamType := ptInt;
  end;
  Func.OnExecute := Handlers.Join;
  Script.AddLibrary(Lib);
  Engine.ObjectBridge := True;
  Engine.Active := True;
end;

procedure VariablesExample;
begin
  StartInProcess;
  CheckEquals(1, Handlers.Startups);
  Script.Variables.Clear;
  Script.Variables.Add.Name := 'x';
  Script.Variables.Add.Name := 'y';
  Script.Variables[0].Value := '2';
  Script.Variables[1].Value := '3';
  Script.RunCode('$z = $x + $y;');
  Same('5', AnsiString(Script.VariableByName('z').Value));
  CheckEquals(2, Script.VariableCount);
end;

procedure StrictLibraryFunction;
begin
  StartInProcess;
  Same('TypeError,int,string', Script.RunCode(
    'try { typed_join("5"); } catch (TypeError $e) { echo "TypeError"; }' +
    '$f = new ReflectionFunction("typed_join");' +
    'echo ",", $f->getParameters()[0]->getType(), ",", $f->getReturnType();'));
end;

procedure TypedValuesAndConstants;
begin
  StartInProcess;
  Script.Variables.Clear;
  Script.AddVariable('a');
  Script.AddVariable('b', 0);
  Script.AddConstant('PI', 3.14);
  Script.AddConstant('APERY', 1.20206);
  Script.AddConstant('NAME', 'x');
  Script.AddConstant('YES', True);
  Script.VariableByName('t').AsFloat := 10;
  Same('NULL,integer,double,3.14,x,true', Script.RunCode(
    'echo gettype($a), ",", gettype($b), ",", gettype($t), ",", PI, ",", NAME, ",", var_export(YES, true);' +
    '$x = 7; $y = $t * 2;'));
  CheckEquals(7, Script.VariableByName('x').AsInteger);
  CheckEquals(20, Script.VariableByName('y').AsInteger);
  CheckEquals(4, Script.ConstantCount);
end;

procedure ReadsAfterExitAndError;
begin
  StartInProcess;
  Script.Variables.Clear;
  Script.RunCode('$q = "kept"; exit;');
  Same('kept', AnsiString(Script.VariableByName('q').Value));
  Script.RunCode('$r = 1; nothing();');
  Check(not Script.Succeeded, 'must fail');
  Check(Handlers.ErrorKind = etError, 'error type');
  CheckEquals(1, Script.VariableByName('r').AsInteger);
end;

procedure LibraryFunction;
begin
  StartInProcess;
  Script.Variables.Clear;
  Same('a:5', Script.RunCode('echo test02("a", "5");'));
end;

procedure PerRunOptions;
const
  Read = 'echo ini_get("memory_limit"), "|", ini_get("default_socket_timeout"),' +
    ' "|", ini_get("max_execution_time"), "|", ini_get("precision");';
begin
  StartInProcess;
  Script.Options.MemoryLimit := '64M';
  Script.Options.DefaultSocketTimeout := 7;
  Script.Options.MaxExecutionTime := 9;
  Script.Options.Custom.Text := 'precision=10';
  Same('64M|7|9|10', Script.RunCode(Read));
  Script.Options.Assign(TPhpScript(Script).Options);
  Script.Options.MemoryLimit := '';
  Script.Options.DefaultSocketTimeout := -1;
  Script.Options.MaxExecutionTime := -1;
  Script.Options.Custom.Clear;
  Check(Pos('96M|', string(Script.RunCode(Read))) = 1, 'restored after the run');
end;

procedure Logging;
begin
  StartInProcess;
  Handlers.LogText := '';
  Script.Options.LogErrors := psOn;
  Script.RunCode('error_log("direct"); trigger_error("careful", E_USER_WARNING);');
  Script.Options.LogErrors := psDefault;
  Check(Pos('direct', Handlers.LogText) > 0, 'error_log: ' + Handlers.LogText);
  Check(Pos('careful', Handlers.LogText) > 0, 'warning: ' + Handlers.LogText);
  Check(Handlers.ErrorKind = etUserWarning, 'user warning');
end;

procedure RunsFilesAndGet;
var
  Name: string;
  F: TextFile;
begin
  StartInProcess;
  Name := IncludeTrailingPathDelimiter(GetTempDir) + 'php-script-test.php';
  AssignFile(F, Name);
  Rewrite(F);
  Write(F, '<?php $made = 4; echo "file";');
  CloseFile(F);
  try
    Same('file', Script.Execute(AnsiString(Name)));
    CheckEquals(4, Script.VariableByName('made').AsInteger);
  finally
    DeleteFile(Name);
  end;
  Script.Variables.Clear;
  Script.RegisterGlobals := False;
  Script.AddVariable('g', 'v');
  Same('v|no', Script.RunCode('echo $_GET["g"], "|", isset($g) ? "yes" : "no";'));
  Script.RegisterGlobals := True;
end;

function ClickTarget(Instance: TPersistent;
  const Args: array of TPhpValue): TPhpValue;
begin
  TTestTarget(Instance).Clicks := TTestTarget(Instance).Clicks + 1;
  Result := TPhpValue.FromInt(TTestTarget(Instance).Clicks);
end;

procedure ObjectInstances;
var
  Button, Other, Inner: TTestTarget;
begin
  StartInProcess;
  Script.Variables.Clear;
  Button := TTestTarget.Create(nil);
  Other := TTestTarget.Create(nil);
  Inner := TTestTarget.Create(nil);
  try
    Button.Name := 'button1';
    Button.Nested := Inner;
    Script.AddObjectInstance(Button);
    Script.AddObjectInstance(Other, 'btn2');
    Same('1|Ok|1', Script.RunCode(
      'echo $button1->click(), "|"; $btn2->Caption = "Ok"; $btn2->Enabled = true;' +
      '$button1->Nested->Caption = "deep"; echo $btn2->caption, "|", $btn2->Enabled;'));
    CheckEquals(1, Button.Clicks);
    Check((Other.Caption = 'Ok') and Other.Enabled, 'properties');
    Check(Inner.Caption = 'deep', 'nested property');
    Script.RunCode('$btn2->missing();');
    Check(not Script.Succeeded, 'unknown method');
    Script.RunCode('$btn2->Missing = 1;');
    Check(not Script.Succeeded, 'unknown property');
    FreeAndNil(Other);
    Script.RunCode('$btn2->Caption = "x";');
    Check(not Script.Succeeded, 'freed instance');
  finally
    Script.RemoveObjectInstance('button1');
    Script.RemoveObjectInstance('btn2');
    Button.Free;
    Other.Free;
    Inner.Free;
  end;
end;

procedure ProcessBackend;
var
  Ini: string;
  F: TextFile;
begin
  Ini := IncludeTrailingPathDelimiter(GetTempDir) + 'php-script-test.ini';
  AssignFile(F, Ini);
  Rewrite(F);
  WriteLn(F, 'precision=5');
  WriteLn(F, 'default_socket_timeout=11');
  CloseFile(F);
  Child := TPhpEngine.Create(nil);
  ChildScript := TPhpScript.Create(nil);
  try
    Child.LibraryPath := ExecutableFile;
    Child.SearchLibraryPath := ExecutableFile = '';
    Child.Backend := pbProcess;
    ChildScript.Engine := Child;
    ChildScript.IniPath := Ini; { starts the engine }
    ChildScript.Options.DefaultSocketTimeout := 12;
    ChildScript.AddVariable('x', 2);
    ChildScript.AddConstant('K', 'k''"\');
    Same('5|12|k''"\', ChildScript.RunCode(
      'echo ini_get("precision"), "|", ini_get("default_socket_timeout"), "|", K;' +
      '$z = $x * 3; $s = "a|b";'));
    CheckEquals(6, ChildScript.VariableByName('z').AsInteger);
    Same('a|b', AnsiString(ChildScript.VariableByName('s').Value));
    ChildScript.RunCode('$inf = INF; $half = 0.5;');
    Same('INF', AnsiString(ChildScript.VariableByName('inf').Value));
    Check(ChildScript.VariableByName('half').AsFloat = 0.5, 'float');
  finally
    ChildScript.Free;
    Child.Free;
    DeleteFile(Ini);
  end;
end;

procedure SilentLoadFailure;
var
  Broken: TPhpEngine;
begin
  Broken := TPhpEngine.Create(nil);
  try
    Broken.LibraryPath := '/nonexistent/libphp.so';
    Broken.ReportDLLError := False;
    Broken.Active := True;
    Check(not Broken.Active and (Broken.LastError <> ''), 'silent failure');
  finally
    Broken.Free;
  end;
end;

procedure RegisterScriptTests(const LibraryPath, Executable: string);
begin
  LibraryFile := LibraryPath;
  ExecutableFile := Executable;
  Test('variables are set and results read', VariablesExample);
  Test('typed variables and constants', TypedValuesAndConstants);
  Test('variables survive exit and fatal errors', ReadsAfterExitAndError);
  Test('a TPHPLibrary function is callable', LibraryFunction);
  Test('script options override the engine for one run', PerRunOptions);
  Test('log messages reach OnLogMessage', Logging);
  Test('files run and RegisterGlobals off uses $_GET', RunsFilesAndGet);
  Test('object instances are usable from PHP', ObjectInstances);
  Test('process backend: ini path, options and values', ProcessBackend);
  Test('a strict library function raises TypeError', StrictLibraryFunction);
  Test('ReportDLLError off records the failure', SilentLoadFailure);
end;

initialization
  Handlers := THandlers.Create;
  RegisterPhpMethod(TTestTarget, 'Click', ClickTarget);

finalization
  Script.Free;
  Engine.Free;
  Lib.Free;
  Handlers.Free;

end.
