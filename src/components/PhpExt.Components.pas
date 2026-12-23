/// Non-visual components usable from both VCL and LCL applications.
unit PhpExt.Components;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Contracts;

type
  { pbAuto: a .dll or .so is loaded in process (pbScript), anything else is run
    as an executable. pbScript uses php_execute_*, pbEval zend_eval_*. }
  TPhpBackend = (pbAuto, pbScript, pbEval, pbProcess);

  TPhpEngine = class(TComponent)
  private
    FLibraryPath: string;
    FActive: Boolean;
    FStreamedActive: Boolean;
    FRuntime: IPhpRuntime;
    FBackend: TPhpBackend;
    FSettings: TStrings;
    FTimeoutMs: Cardinal;
    procedure SetSettings(Value: TStrings);
    function CreateRuntime: IPhpRuntime;
    procedure SetActive(Value: Boolean);
  protected
    procedure Loaded; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// Replaces the embedded engine, for example with a test double.
    procedure UseRuntime(const Value: IPhpRuntime);
    property Runtime: IPhpRuntime read FRuntime;
  published
    property LibraryPath: string read FLibraryPath write FLibraryPath;
    property Active: Boolean read FActive write SetActive default False;
    property Backend: TPhpBackend read FBackend write FBackend default pbAuto;
    { the next two apply to the process backend }
    property IniSettings: TStrings read FSettings write SetSettings;
    property TimeoutMs: Cardinal read FTimeoutMs write FTimeoutMs default 30000;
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
    /// Compiles Code without running it; messages are in Output.
    function CheckSyntax: Boolean;
    property RawOutput: RawByteString read FRawOutput;
    property Output: string read GetOutput;
    property Succeeded: Boolean read FSucceeded;
  published
    property Engine: TPhpEngine read FEngine write SetEngine;
    property Code: TStrings read FCode write SetCode;
    property Variables: TStrings read FVariables write SetVariables;
    property OnExecuted: TNotifyEvent read FOnExecuted write FOnExecuted;
  end;

function IsSharedLibrary(const Path: string): Boolean;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Embed.Script, PhpExt.Engine.Script, PhpExt.Engine.Eval, PhpExt.Process.Runtime;

function IsSharedLibrary(const Path: string): Boolean;
var
  Name: string;
begin
  Name := LowerCase(ExtractFileName(Path));
  Result := (ExtractFileExt(Name) = '.dll') or (ExtractFileExt(Name) = '.so') or
    (Pos('.so.', Name) > 0);
end;

constructor TPhpEngine.Create(AOwner: TComponent);
begin
  inherited;
  FSettings := TStringList.Create;
  FTimeoutMs := DefaultTimeoutMs;
end;

destructor TPhpEngine.Destroy;
begin
  FRuntime := nil;
  FSettings.Free;
  inherited;
end;

procedure TPhpEngine.SetSettings(Value: TStrings);
begin
  FSettings.Assign(Value);
end;

function TPhpEngine.CreateRuntime: IPhpRuntime;
begin
  if (FBackend = pbScript) or ((FBackend = pbAuto) and IsSharedLibrary(FLibraryPath)) then
    Result := TPhpScriptEngine.Create(FLibraryPath)
  else if FBackend = pbEval then
    Result := TPhpEvalEngine.Create(FLibraryPath)
  else
    Result := TPhpProcessRuntime.Create(FLibraryPath, FSettings, FTimeoutMs);
end;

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
      FRuntime := CreateRuntime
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

function TPhpScript.CheckSyntax: Boolean;
var
  Outcome: TPhpRunResult;
begin
  if (FEngine = nil) or not FEngine.Active then
    raise EPhpEmbed.Create('An active TPhpEngine is required');
  Outcome := CheckScript(FEngine.Runtime, UTF8Encode(FCode.Text));
  FRawOutput := Outcome.Output;
  FSucceeded := Outcome.Success;
  Result := Outcome.Success;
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
