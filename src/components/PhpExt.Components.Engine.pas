/// TPhpEngine, usable from VCL and LCL applications.
unit PhpExt.Components.Engine;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Contracts, PhpExt.Embed.PhpRuntime, PhpExt.Embed.HostModule, PhpExt.Core.Limits,
  PhpExt.Components.Options, PhpExt.Components.EngineClient,
  PhpExt.Components.PhpLibrary;

type
  { pbAuto: a .dll or .so is loaded in process (pbScript), anything else is run
    as an executable. pbScript uses php_execute_*, pbEval zend_eval_*. }
  TPhpBackend = (pbAuto, pbScript, pbEval, pbProcess);

  TPhpEngine = class(TComponent)
  private
    FClients, FLibraries, FBound: TList;
    FLibraryModule: IPhpHostModule;
    FOptions: TPhpOptions;
    FIniPath, FDllFolder, FLastError: string;
    FMaxInputTime: Integer;
    FObjectBridge, FHasObjects: Boolean;
    FHtmlErrors, FSearchLibraryPath, FReportDllError: Boolean;
    FOnEngineStartup, FOnEngineShutdown: TNotifyEvent;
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
    procedure SetOptions(Value: TPhpOptions);
    function Module: IPhpHostModule;
    procedure Started;
    procedure Stopping;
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
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// Replaces the embedded engine, for example with a test double.
    procedure UseRuntime(const Value: IPhpRuntime);
    property Runtime: IPhpRuntime read FRuntime;
    /// Application functions and classes; set before Active (in-process only).
    property HostModule: IPhpHostModule read FHostModule write FHostModule;
    /// Call before PHP starts: its functions cannot be added later.
    procedure AddLibrary(Value: TPHPLibrary);
    procedure Attach(Client: TPhpEngineClient);
    procedure Detach(Client: TPhpEngineClient);
    /// The library or executable that activation would load.
    function LocateLibrary: string;
    /// Why activation failed when ReportDLLError is False.
    property LastError: string read FLastError;
    /// True once PHP was given the object functions.
    property HasObjects: Boolean read FHasObjects;
  published
    /// php.ini file or its folder. Empty: PHP's own search.
    property IniPath: string read FIniPath write FIniPath;
    /// Applied when PHP starts; they override the .ini file.
    property Options: TPhpOptions read FOptions write SetOptions;
    property MaxInputTime: Integer read FMaxInputTime write FMaxInputTime default 0;
    property HTMLErrors: Boolean read FHtmlErrors write FHtmlErrors default False;
    /// With an empty LibraryPath, search PHP_LIB_PATH and PATH.
    property SearchLibraryPath: Boolean read FSearchLibraryPath
      write FSearchLibraryPath default False;
    /// With an empty LibraryPath, the folder that holds PHP.
    property DLLFolder: string read FDllFolder write FDllFolder;
    property ReportDLLError: Boolean read FReportDllError write FReportDllError default True;
    /// Prepare for AddObjectInstance calls made after activation.
    property ObjectBridge: Boolean read FObjectBridge write FObjectBridge default False;
    property OnEngineStartup: TNotifyEvent read FOnEngineStartup write FOnEngineStartup;
    property OnEngineShutdown: TNotifyEvent read FOnEngineShutdown write FOnEngineShutdown;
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
  PhpExt.Thread.Shared, PhpExt.Embed.Context, PhpExt.Embed.Locate,
  PhpExt.Components.Settings, PhpExt.Components.LibraryModule;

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
  FOptions := TPhpOptions.Create;
  FClients := TList.Create;
  FLibraries := TList.Create;
  FBound := TList.Create;
  FReportDllError := True;
end;

destructor TPhpEngine.Destroy;
begin
  Destroying;
  if FActive then
    Stopping;
  ReleaseRuntime;
  FBound.Free;
  FLibraries.Free;
  FClients.Free;
  FOptions.Free;
  FSettings.Free;
  FOpenBaseDirs.Free;
  FDisabled.Free;
  inherited;
end;

procedure TPhpEngine.SetOptions(Value: TPhpOptions);
begin
  FOptions.Assign(Value);
end;

procedure TPhpEngine.AddLibrary(Value: TPHPLibrary);
begin
  if (Value = nil) or (FLibraries.IndexOf(Value) >= 0) then
    Exit;
  if (FLibraryModule <> nil) and (FBound.IndexOf(Value) < 0) then
    raise EPhpEmbed.Create('Add libraries before PHP starts');
  if FActive and (FBound.IndexOf(Value) < 0) and not (csDesigning in ComponentState) then
    raise EPhpEmbed.Create('Add libraries before the engine is active');
  FLibraries.Add(Value);
  Value.FreeNotification(Self);
end;

procedure TPhpEngine.Attach(Client: TPhpEngineClient);
begin
  if FClients.IndexOf(Client) < 0 then
    FClients.Add(Client);
end;

procedure TPhpEngine.Detach(Client: TPhpEngineClient);
begin
  FClients.Remove(Client);
end;

procedure TPhpEngine.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation <> opRemove) or (FLibraries = nil) then
    Exit;
  FLibraries.Remove(AComponent);
  FBound.Remove(AComponent);
  if FClients <> nil then
    FClients.Remove(AComponent);
end;

function TPhpEngine.Module: IPhpHostModule;
var
  I: Integer;
  Objects: Boolean;
begin
  Objects := FObjectBridge;
  for I := 0 to FClients.Count - 1 do
  begin
    TPhpEngineClient(FClients[I]).CollectLibraries(FLibraries);
    Objects := Objects or TPhpEngineClient(FClients[I]).NeedsObjects;
  end;
  if (FLibraries.Count = 0) and not Objects then
    Exit(FHostModule);
  if FHostModule <> nil then
    raise EPhpEmbed.Create('Use either HostModule or libraries and objects');
  if FLibraryModule = nil then
  begin
    FBound.Clear;
    for I := 0 to FLibraries.Count - 1 do
      if FBound.IndexOf(FLibraries[I]) < 0 then
      begin
        FBound.Add(FLibraries[I]);
        TPHPLibrary(FLibraries[I]).FreeNotification(Self);
      end;
    FLibraryModule := BuildLibraryModule(FBound, Objects);
    FHasObjects := Objects;
  end;
  Result := FLibraryModule;
end;

function TPhpEngine.LocateLibrary: string;
begin
  Result := FLibraryPath;
  if (Result = '') and ((FDllFolder <> '') or FSearchLibraryPath) then
    Result := LocatePhp(FDllFolder, FBackend <> pbProcess,
      FBackend in [pbAuto, pbProcess], FSearchLibraryPath)
  else if (Result <> '') and (ExtractFilePath(Result) = '') and (FDllFolder <> '') then
    Result := IncludeTrailingPathDelimiter(FDllFolder) + Result;
end;

procedure TPhpEngine.Started;
var
  I: Integer;
begin
  if Assigned(FOnEngineStartup) then
    FOnEngineStartup(Self);
  for I := 0 to FClients.Count - 1 do
    TPhpEngineClient(FClients[I]).EngineStarted;
end;

procedure TPhpEngine.Stopping;
var
  I: Integer;
begin
  if csDesigning in ComponentState then
    Exit;
  for I := 0 to FClients.Count - 1 do
    TPhpEngineClient(FClients[I]).EngineStopped;
  if Assigned(FOnEngineShutdown) then
    FOnEngineShutdown(Self);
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
  Generated: TPhpNamedList;
  WallClockMs: Int64;
  Path: string;
  Extension: IPhpHostModule;
begin
  Path := LocateLibrary;
  Settings := TStringList.Create;
  try
    Settings.Assign(FSettings);
    Generated := nil;
    FOptions.Collect(Generated);
    if FMaxInputTime > 0 then
      AddSetting(Generated, 'max_input_time', IntToStr(FMaxInputTime));
    if FHtmlErrors then
      AddSetting(Generated, 'html_errors', '1');
    SettingsToLines(Generated, Settings);
    AddLimitSettings(Limits, ScriptDirectory, Settings); { limits win }
    Extension := Module;
    if (FIniPath <> '') and not (FileExists(FIniPath) or DirectoryExists(FIniPath)) then
      raise EPhpEmbed.Create('IniPath does not exist');
    if (FBackend = pbScript) or ((FBackend = pbAuto) and IsSharedLibrary(Path)) then
      Result := TPhpScriptEngine.Create(Path, Settings, Extension, FIniPath)
    else if FBackend = pbEval then
      Result := TPhpEvalEngine.Create(Path, Settings, Extension, FIniPath)
    else
    begin
      if Extension <> nil then
        raise EPhpEmbed.Create('The process backend cannot call the application');
      { a child process can also be stopped by wall clock time }
      WallClockMs := FTimeoutMs;
      if (FTimeoutSeconds > 0) and (Int64(FTimeoutSeconds) * 1000 < WallClockMs) then
        WallClockMs := Int64(FTimeoutSeconds) * 1000;
      Result := TPhpProcessRuntime.Create(Path, Settings, Cardinal(WallClockMs),
        FIniPath);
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
  if csDesigning in ComponentState then
  begin
    FActive := Value;
    Exit;
  end;
  if Value then
  begin
    FLastError := '';
    try
      FRuntime := CreateRuntime;
    except
      on E: Exception do
      begin
        if FReportDllError then
          raise;
        FLastError := E.Message;
        Exit;
      end;
    end;
    FActive := True;
    Started;
  end
  else
  begin
    Stopping;
    ReleaseRuntime;
    FActive := False;
  end;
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
