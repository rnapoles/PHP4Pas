/// Non-visual components usable from both VCL and LCL applications.
unit PhpExt.Components;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Contracts;

type
  TPhpEngine = class(TComponent)
  private
    FLibraryPath: string;
    FActive: Boolean;
    FStreamedActive: Boolean;
    FRuntime: IPhpRuntime;
    procedure SetActive(Value: Boolean);
  protected
    procedure Loaded; override;
  public
    /// Replaces the embedded engine, for example with a test double.
    procedure UseRuntime(const Value: IPhpRuntime);
    property Runtime: IPhpRuntime read FRuntime;
  published
    property LibraryPath: string read FLibraryPath write FLibraryPath;
    property Active: Boolean read FActive write SetActive default False;
  end;

  TPhpScript = class(TComponent)
  private
    FEngine: TPhpEngine;
    FCode, FVariables: TStrings;
    FRawOutput: RawByteString;
    FSucceeded: Boolean;
    FOnExecuted: TNotifyEvent;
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
    property RawOutput: RawByteString read FRawOutput;
    property Output: string read GetOutput;
    property Succeeded: Boolean read FSucceeded;
  published
    property Engine: TPhpEngine read FEngine write SetEngine;
    property Code: TStrings read FCode write SetCode;
    property Variables: TStrings read FVariables write SetVariables;
    property OnExecuted: TNotifyEvent read FOnExecuted write FOnExecuted;
  end;

implementation

uses
  PhpExt.Embed.Runtime, PhpExt.Embed.Script;

procedure TPhpEngine.SetActive(Value: Boolean);
begin
  if csLoading in ComponentState then
  begin
    FStreamedActive := Value; { LibraryPath may not be loaded yet }
    Exit;
  end;
  if Value = FActive then
    Exit;
  { The IDE must never start PHP inside its own process }
  if not (csDesigning in ComponentState) then
    if Value then
      FRuntime := TEmbeddedPhp.Create(FLibraryPath)
    else
      FRuntime := nil;
  FActive := Value;
end;

procedure TPhpEngine.Loaded;
begin
  inherited;
  if FStreamedActive then
    SetActive(True);
end;

procedure TPhpEngine.UseRuntime(const Value: IPhpRuntime);
begin
  FRuntime := Value;
  FActive := Value <> nil;
end;

constructor TPhpScript.Create(AOwner: TComponent);
begin
  inherited;
  FCode := TStringList.Create;
  FVariables := TStringList.Create;
end;

destructor TPhpScript.Destroy;
begin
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

procedure TPhpScript.Execute;
var
  Outcome: TPhpRunResult;
begin
  if (FEngine = nil) or not FEngine.Active then
    raise EPhpEmbed.Create('An active TPhpEngine is required');
  Outcome := RunScript(FEngine.Runtime, UTF8Encode(FCode.Text), FVariables);
  FRawOutput := Outcome.Output;
  FSucceeded := Outcome.Success;
  if Assigned(FOnExecuted) then
    FOnExecuted(Self);
end;

end.
