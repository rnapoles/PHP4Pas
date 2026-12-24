/// TPhpEngine, usable from VCL and LCL applications.
unit PhpExt.Components.Engine;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Contracts, PhpExt.Embed.PhpRuntime, PhpExt.Embed.HostModule, PhpExt.Core.Limits;

type
  { pbAuto: a .dll or .so is loaded in process (pbScript), anything else is run
    as an executable. pbScript uses php_execute_*, pbEval zend_eval_*. }
  TPhpBackend = (pbAuto, pbScript, pbEval, pbProcess);

  TPhpEngine = class(TComponent)
  private
    FLibraryPath: string;
    FActive: Boolean;
    FThreaded: Boolean;
    FStreamedActive: Boolean;
    FRuntime: IPhpRuntime;
    FHostModule: IPhpHostModule;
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
    function CreateDirectRuntime: IPhpRuntime;
    procedure ReleaseRuntime;
    procedure SetThreaded(Value: Boolean);
    procedure SetActive(Value: Boolean);
  protected
    procedure Loaded; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// Replaces the embedded engine, for example with a test double.
    procedure UseRuntime(const Value: IPhpRuntime);
    property Runtime: IPhpRuntime read FRuntime;
    /// Application functions and classes; set before Active (in-process only).
    property HostModule: IPhpHostModule read FHostModule write FHostModule;
  published
    property LibraryPath: string read FLibraryPath write FLibraryPath;
    /// PHP starts, runs and stops on a dedicated thread, which enables
    /// TPhpScript.ExecuteAsync. Host functions then run on that thread and must
    /// use TThread.Synchronize or Queue to reach the user interface.
    property Threaded: Boolean read FThreaded write SetThreaded default False;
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

function IsSharedLibrary(const Path: string): Boolean;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Embed.EmbedError, PhpExt.Embed.Script, PhpExt.Engine.Script, PhpExt.Engine.Eval, PhpExt.Process.Runtime,
  PhpExt.Embed.TempFile, PhpExt.Thread.BackgroundRuntime, PhpExt.Thread.Runtime,
  PhpExt.Thread.Shared;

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
  Destroying;
  ReleaseRuntime;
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
begin
  if FThreaded then
    Result := TPhpThreadRuntime.Create(AcquirePhpThread, CreateDirectRuntime)
  else
    Result := CreateDirectRuntime;
end;

procedure TPhpEngine.ReleaseRuntime;
var
  Background: IPhpBackgroundRuntime;
begin
  { waits for a running script; a pending run may still hold a reference }
  if Supports(FRuntime, IPhpBackgroundRuntime, Background) then
    Background.Close;
  FRuntime := nil;
end;

procedure TPhpEngine.SetThreaded(Value: Boolean);
begin
  if Value = FThreaded then
    Exit;
  if FActive and not (csDesigning in ComponentState) then
    raise EPhpEmbed.Create('Set Threaded while the engine is inactive');
  FThreaded := Value;
end;

function TPhpEngine.CreateDirectRuntime: IPhpRuntime;
var
  Settings: TStrings;
  WallClockMs: Int64;
begin
  Settings := TStringList.Create;
  try
    Settings.Assign(FSettings);
    AddLimitSettings(Limits, ScriptDirectory, Settings);
    if (FBackend = pbScript) or ((FBackend = pbAuto) and IsSharedLibrary(FLibraryPath)) then
      Result := TPhpScriptEngine.Create(FLibraryPath, Settings, FHostModule)
    else if FBackend = pbEval then
      Result := TPhpEvalEngine.Create(FLibraryPath, Settings, FHostModule)
    else
    begin
      if FHostModule <> nil then
        raise EPhpEmbed.Create('The process backend cannot call the application');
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
      ReleaseRuntime;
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


end.
