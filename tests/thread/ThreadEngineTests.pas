/// Background execution against a real PHP library (ParamStr(1)).
unit ThreadEngineTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  TestKit, PhpExt.Components.Engine, PhpExt.Components.Script;

var
  Engine: TPhpEngine; { PHP starts once per process }
  Script: TPhpScript;

procedure Start;
begin
  Engine := TPhpEngine.Create(nil);
  Engine.LibraryPath := ParamStr(1);
  Engine.Threaded := True;
  Engine.Active := True;
  Script := TPhpScript.Create(nil);
  Script.Engine := Engine;
end;

procedure WaitForScript;
var
  I: Integer;
begin
  for I := 1 to 1000 do
    if Script.Running then
      CheckSynchronize(10);
  Check(not Script.Running, 'script did not finish');
end;

procedure RunsAsync;
begin
  Start;
  Script.Code.Text := '<?php usleep(200000); echo $name;';
  Script.Variables.AddRawString('name=background');
  Script.ExecuteAsync;
  Check(Script.Running, 'ExecuteAsync blocked');
  WaitForScript;
  Check(Script.Succeeded, 'script failed');
  CheckEquals(RawByteString('background'), Script.RawOutput);
end;

procedure ReportsErrors;
begin
  Script.Code.Text := '<?php throw new RuntimeException("boom");';
  Script.ExecuteAsync;
  WaitForScript;
  Check(not Script.Succeeded, 'exception ignored');
  Check((Length(Script.Errors) = 1) and (Script.Errors[0].Message = 'boom'),
    'error not reported');
end;

procedure RunsSynchronously;
begin
  Script.Code.Text := '<?php echo 6 * 7;';
  Script.Execute;
  CheckEquals(RawByteString('42'), Script.RawOutput);
  Check(Script.CheckSyntax, 'syntax check failed');
end;

procedure ShutsDown;
begin
  Script.Code.Text := '<?php usleep(100000);';
  Script.ExecuteAsync;
  Script.Free;
  Engine.Free;
  CheckSynchronize(20);
end;

initialization
  Test('a real script runs on the PHP thread', RunsAsync);
  Test('background errors are reported', ReportsErrors);
  Test('synchronous calls use the PHP thread', RunsSynchronously);
  Test('PHP shuts down with a script still queued', ShutsDown);

end.
