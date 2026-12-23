/// Non-visual components usable from both VCL and LCL applications.
unit PhpExt.Components;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Contracts, PhpExt.Embed.Errors, PhpExt.Core.Limits;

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
    FTimeoutSeconds, FMemoryLimitMB: Integer;
    FOpenBaseDirs, FDisabled: TStrings;
    FBlockProcesses, FAllowOverrides: Boolean;
    procedure SetSettings(Value: TStrings);
    procedure SetOpenBaseDirs(Value: TStrings);
    procedure SetDisabled(Value: TStrings);
    function Limits: TScriptLimits;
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
    { extra php.ini lines; TimeoutMs applies to the process backend only }
    property IniSettings: TStrings read FSettings write SetSettings;
    property TimeoutMs: Cardinal read FTimeoutMs write FTimeoutMs default 30000;
    { limits; set them before Active. They are not a full sandbox }
    property TimeoutSeconds: Integer read FTimeoutSeconds write FTimeoutSeconds default 0;
    property MemoryLimitMB: Integer read FMemoryLimitMB write FMemoryLimitMB default 0;
    property OpenBaseDirs: TStrings read FOpenBaseDirs write SetOpenBaseDirs;
    property DisabledFunctions: TStrings read FDisabled write SetDisabled;
    property BlockProcesses: Boolean read FBlockProcesses write FBlockProcesses default False;
    property AllowScriptOverrides: Boolean read FAllowOverrides write FAllowOverrides default False;
  end;

  TPhpScript = class(TComponent)
  private
    FEngine: TPhpEngine;
    FCode, FVariables: TStrings;
    FRawOutput: RawByteString;
    FErrors: TPhpErrors;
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
    /// Of the last Execute or CheckSyntax, in the order they occurred.
    property Errors: TPhpErrors read FErrors;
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
  PhpExt.Embed.Script, PhpExt.Engine.Script, PhpExt.Engine.Eval, PhpExt.Process.Runtime,
  PhpExt.Embed.TempFile;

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
  FOpenBaseDirs := TStringList.Create;
  FDisabled := TStringList.Create;
  FTimeoutMs := DefaultTimeoutMs;
end;

destructor TPhpEngine.Destroy;
begin
  FRuntime := nil;
  FSettings.Free;
  FOpenBaseDirs.Free;
  FDisabled.Free;
  inherited;
end;

procedure TPhpEngine.SetSettings(Value: TStrings);
begin
  FSettings.Assign(Value);
end;

procedure TPhpEngine.SetOpenBaseDirs(Value: TStrings);
begin
  FOpenBaseDirs.Assign(Value);
end;

procedure TPhpEngine.SetDisabled(Value: TStrings);
begin
  FDisabled.Assign(Value);
end;

function TPhpEngine.Limits: TScriptLimits;
var
  I: Integer;
begin
  Result := TScriptLimits.None;
  Result.TimeoutSeconds := FTimeoutSeconds;
  Result.MemoryLimitMB := FMemoryLimitMB;
  Result.BlockProcesses := FBlockProcesses;
  Result.AllowScriptOverrides := FAllowOverrides;
  SetLength(Result.OpenBaseDirs, FOpenBaseDirs.Count);
  for I := 0 to FOpenBaseDirs.Count - 1 do
    Result.OpenBaseDirs[I] := FOpenBaseDirs[I];
  SetLength(Result.DisabledFunctions, FDisabled.Count);
  for I := 0 to FDisabled.Count - 1 do
    Result.DisabledFunctions[I] := FDisabled[I];
end;

function TPhpEngine.CreateRuntime: IPhpRuntime;
var
  Settings: TStrings;
  WallClockMs: Int64;
begin
  Settings := TStringList.Create;
  try
    Settings.Assign(FSettings);
    AddLimitSettings(Limits, ScriptDirectory, Settings);
    if (FBackend = pbScript) or ((FBackend = pbAuto) and IsSharedLibrary(FLibraryPath)) then
      Result := TPhpScriptEngine.Create(FLibraryPath, Settings)
    else if FBackend = pbEval then
      Result := TPhpEvalEngine.Create(FLibraryPath, Settings)
    else
    begin
      { a child process can also be stopped by wall clock time }
      WallClockMs := FTimeoutMs;
      if (FTimeoutSeconds > 0) and (Int64(FTimeoutSeconds) * 1000 < WallClockMs) then
        WallClockMs := Int64(FTimeoutSeconds) * 1000;
      Result := TPhpProcessRuntime.Create(FLibraryPath, Settings, Cardinal(WallClockMs));
    end;
  finally
    Settings.Free;
  end;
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
  FErrors := Outcome.Errors;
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
  FErrors := Outcome.Errors;
  FSucceeded := Outcome.Success;
  if Assigned(FOnExecuted) then
    FOnExecuted(Self);
end;

end.
