/// TPhpScript runs source text on a TPhpEngine.
unit PhpExt.Components.Script;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Contracts, PhpExt.Embed.Errors, PhpExt.Components.Engine,
  PhpExt.Components.BackgroundRun;

type
  TPhpScript = class(TComponent)
  private
    FEngine: TPhpEngine;
    FCode, FVariables: TStrings;
    FRawOutput: RawByteString;
    FErrors: TPhpErrors;
    FSucceeded: Boolean;
    FOnExecuted: TNotifyEvent;
    FRun: TPhpBackgroundRun;
    procedure CheckReady;
    procedure Store(const Outcome: TPhpRunResult);
    procedure RunFinished(const Outcome: TPhpRunResult);
    function GetRunning: Boolean;
    procedure SetEngine(Value: TPhpEngine);
    procedure SetCode(Value: TStrings);
    procedure SetVariables(Value: TStrings);
    function GetOutput: string;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Execute;
    /// Returns at once; needs a Threaded engine. OnExecuted fires on the main
    /// thread. Scripts of all engines run one after another. A failure to run
    /// is reported in Errors. Console programs must call CheckSynchronize.
    procedure ExecuteAsync;
    /// True from ExecuteAsync until just before OnExecuted.
    property Running: Boolean read GetRunning;
    /// Compiles Code without running it; messages are in Output.
    function CheckSyntax: Boolean;
    property RawOutput: RawByteString read FRawOutput;
    property Output: string read GetOutput;
    property Succeeded: Boolean read FSucceeded;
    /// Of the last Execute or CheckSyntax, in the order they occurred.
    property Errors: TPhpErrors read FErrors;
  published
    property Engine: TPhpEngine read FEngine write SetEngine;
    property Code: TStrings read FCode write SetCode;
    property Variables: TStrings read FVariables write SetVariables;
    property OnExecuted: TNotifyEvent read FOnExecuted write FOnExecuted;
  end;


implementation

uses
  PhpExt.Embed.Script, PhpExt.Embed.EmbedError, PhpExt.Thread.BackgroundRuntime,
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};

constructor TPhpScript.Create(AOwner: TComponent);
begin
  inherited;
  FCode := TStringList.Create;
  FVariables := TStringList.Create;
end;

destructor TPhpScript.Destroy;
begin
  if FRun <> nil then
    FRun.Detach;
  FVariables.Free;
  FCode.Free;
  inherited;
end;

procedure TPhpScript.SetEngine(Value: TPhpEngine);
begin
  if FEngine = Value then
    Exit;
  if FEngine <> nil then
    FEngine.RemoveFreeNotification(Self);
  FEngine := Value;
  if FEngine <> nil then
    FEngine.FreeNotification(Self);
end;

procedure TPhpScript.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FEngine) then
    FEngine := nil;
end;

procedure TPhpScript.SetCode(Value: TStrings);
begin
  FCode.Assign(Value);
end;

procedure TPhpScript.SetVariables(Value: TStrings);
begin
  FVariables.Assign(Value);
end;

function TPhpScript.GetOutput: string;
begin
{$IFDEF FPC}
  Result := string(AnsiString(FRawOutput)); { LCL strings are UTF-8 }
{$ELSE}
  Result := UTF8ToString(FRawOutput);
{$ENDIF}
end;

procedure TPhpScript.CheckReady;
begin
  if (FEngine = nil) or not FEngine.Active then
    raise EPhpEmbed.Create('An active TPhpEngine is required');
  if Running then
    raise EPhpEmbed.Create('The script is still running');
end;

function TPhpScript.GetRunning: Boolean;
begin
  Result := FRun <> nil;
end;

procedure TPhpScript.Store(const Outcome: TPhpRunResult);
begin
  FRawOutput := Outcome.Output;
  FErrors := Outcome.Errors;
  FSucceeded := Outcome.Success;
end;

function TPhpScript.CheckSyntax: Boolean;
var
  Outcome: TPhpRunResult;
begin
  CheckReady;
  Outcome := CheckScript(FEngine.Runtime, UTF8Encode(FCode.Text));
  Store(Outcome);
  Result := Outcome.Success;
end;

procedure TPhpScript.Execute;
begin
  CheckReady;
  Store(RunScript(FEngine.Runtime, UTF8Encode(FCode.Text), FVariables));
  if Assigned(FOnExecuted) then
    FOnExecuted(Self);
end;

procedure TPhpScript.ExecuteAsync;
var
  Background: IPhpBackgroundRuntime;
begin
  CheckReady;
  if not Supports(FEngine.Runtime, IPhpBackgroundRuntime, Background) then
    raise EPhpEmbed.Create('ExecuteAsync needs a Threaded engine');
  BuildBootstrap(FVariables, ''); { reject bad variables here, not later }
  FRun := TPhpBackgroundRun.Create(Background, UTF8Encode(FCode.Text),
    FVariables, RunFinished);
  try
    FRun.Start;
  except
    FreeAndNil(FRun);
    raise;
  end;
end;

procedure TPhpScript.RunFinished(const Outcome: TPhpRunResult);
begin
  FRun := nil; { it frees itself }
  if (FEngine <> nil) and (csDestroying in FEngine.ComponentState) then
    Exit;
  Store(Outcome);
  if Assigned(FOnExecuted) then
    FOnExecuted(Self);
end;

end.
