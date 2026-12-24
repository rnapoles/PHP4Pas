unit BackgroundRunTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  TestKit, PhpExt.Embed.Contracts, PhpExt.Embed.PhpRuntime,
  PhpExt.Embed.EmbedError, PhpExt.Thread.Shared, PhpExt.Thread.Runtime,
  PhpExt.Components.Engine, PhpExt.Components.Script;

type
  { records the thread it was used on }
  TSlowRuntime = class(TInterfacedObject, IPhpRuntime)
    destructor Destroy; override;
    function RunFile(const FileName: string): TPhpRunResult;
    function CheckSyntax(const FileName: string): TPhpRunResult;
  end;

  TFixture = class
    Engine: TPhpEngine;
    Script: TPhpScript;
    Calls: Integer;
    constructor Create;
    destructor Destroy; override;
    function NewRuntime: IPhpRuntime;
    procedure Executed(Sender: TObject);
    procedure WaitForScript;
  end;

var
  RunThread, FreeThread: TThreadID;

destructor TSlowRuntime.Destroy;
begin
  FreeThread := TThread.CurrentThread.ThreadID;
  inherited;
end;

function TSlowRuntime.RunFile(const FileName: string): TPhpRunResult;
begin
  RunThread := TThread.CurrentThread.ThreadID;
  Sleep(100);
  Result.Success := True;
  Result.Errors := nil;
  Result.Output := 'done';
end;

function TSlowRuntime.CheckSyntax(const FileName: string): TPhpRunResult;
begin
  Result := RunFile(FileName);
end;

constructor TFixture.Create;
begin
  inherited;
  RunThread := MainThreadID;
  FreeThread := MainThreadID;
  Engine := TPhpEngine.Create(nil);
  Script := TPhpScript.Create(nil);
  Script.Engine := Engine;
  Script.OnExecuted := Executed;
  Engine.UseRuntime(TPhpThreadRuntime.Create(AcquirePhpThread, NewRuntime));
end;

destructor TFixture.Destroy;
begin
  Script.Free;
  Engine.Free;
  inherited;
end;

function TFixture.NewRuntime: IPhpRuntime;
begin
  Result := TSlowRuntime.Create;
end;

procedure TFixture.Executed(Sender: TObject);
begin
  Check(TThread.CurrentThread.ThreadID = MainThreadID, 'event off the main thread');
  Inc(Calls);
end;

procedure TFixture.WaitForScript;
var
  I: Integer;
begin
  for I := 1 to 500 do
    if Script.Running then
      CheckSynchronize(10);
  Check(not Script.Running, 'script did not finish');
end;

procedure RunsInBackground;
var F: TFixture;
begin
  F := TFixture.Create;
  try
    F.Script.ExecuteAsync;
    Check(F.Script.Running, 'ExecuteAsync blocked');
    CheckEquals(0, F.Calls);
    F.WaitForScript;
    CheckEquals(1, F.Calls);
    CheckEquals(RawByteString('done'), F.Script.RawOutput);
    Check(RunThread <> MainThreadID, 'ran on the main thread');
  finally
    F.Free;
  end;
  Check(FreeThread = RunThread, 'released on another thread');
end;

procedure RejectsOverlap;
var F: TFixture; Raised: Boolean;
begin
  F := TFixture.Create;
  try
    F.Script.ExecuteAsync;
    Raised := False;
    try
      F.Script.Execute;
    except
      on EPhpEmbed do Raised := True;
    end;
    Check(Raised, 'overlapping run accepted');
    F.WaitForScript;
    F.Script.Execute;
    CheckEquals(2, F.Calls);
    Check(RunThread <> MainThreadID, 'Execute left the PHP thread');
  finally
    F.Free;
  end;
end;

procedure DeactivationWaits;
var F: TFixture;
begin
  F := TFixture.Create;
  try
    F.Script.ExecuteAsync;
    F.Engine.Active := False;
    Check(FreeThread <> MainThreadID, 'engine not released');
    F.WaitForScript;
    CheckEquals(1, F.Calls);
    CheckEquals(RawByteString('done'), F.Script.RawOutput);
  finally
    F.Free;
  end;
end;

procedure FreeingWhileRunningIsSafe;
var F: TFixture;
begin
  F := TFixture.Create;
  try
    F.Script.ExecuteAsync;
  finally
    F.Free;
  end;
  CheckSynchronize(20);
end;

initialization
  Test('background script reports on the main thread', RunsInBackground);
  Test('background script rejects an overlapping run', RejectsOverlap);
  Test('deactivating an engine waits for its script', DeactivationWaits);
  Test('freeing components during a run is safe', FreeingWhileRunningIsSafe);

end.
