/// TPhpScript runs source text or files on a TPhpEngine.
unit PhpExt.Components.Script;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Contracts, PhpExt.Embed.Context, PhpExt.Embed.Errors,
  PhpExt.Components.Engine, PhpExt.Components.BackgroundRun,
  PhpExt.Components.Options, PhpExt.Components.EngineClient,
  PhpExt.Components.Variable, PhpExt.Components.Variables,
  PhpExt.Components.Constant, PhpExt.Components.Constants,
  PhpExt.Components.PhpLibrary, PhpExt.Components.LibraryRefs,
  PhpExt.Components.ScriptErrors;

type
  TPhpScript = class(TPhpEngineClient)
  private
    FEngine: TPhpEngine;
    FCode: TStrings;
    FVariables, FResults: TPHPVariables;
    FConstants: TPHPConstants;
    FLibraries: TPhpLibraryRefs;
    FObjects: TStringList; { name, handle }
    FOptions: TPhpOptions;
    FRawOutput: RawByteString;
    FErrors: TPhpErrors;
    FSucceeded, FWaitForShutdown, FHandleErrors, FRegisterGlobals,
    FHtmlErrors, FReportDllError: Boolean;
    FIniPath, FDllFolder: string;
    FMaxInputTime: Integer;
    FOnExecuted, FOnEngineStartup, FOnEngineShutdown: TNotifyEvent;
    FOnScriptError: TPHPErrorEvent;
    FOnLogMessage: TPHPLogMessage;
    FRun: TPhpBackgroundRun;
    function CheckReady: Boolean;
    function BuildContext(const Code: RawByteString): TPhpRunContext;
    procedure Store(const Outcome: TPhpRunResult; Context: TPhpRunContext);
    procedure RunFinished(const Outcome: TPhpRunResult; Context: TPhpRunContext);
    procedure Run(const FileName: string; const Code: RawByteString);
    function GetRunning: Boolean;
    function GetEngineActive: Boolean;
    function GetConstantCount: Integer;
    function GetVariableCount: Integer;
    procedure SetEngine(Value: TPhpEngine);
    procedure SetCode(Value: TStrings);
    procedure SetVariables(Value: TPHPVariables);
    procedure SetConstants(Value: TPHPConstants);
    procedure SetLibraries(Value: TPhpLibraryRefs);
    procedure SetOptions(Value: TPhpOptions);
    function GetOutput: string;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure LibraryAssigned(Value: TPHPLibrary);
  public
    procedure EngineStarted; override;
    procedure EngineStopped; override;
    procedure CollectLibraries(List: TList); override;
    function NeedsObjects: Boolean; override;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// Runs Code. Returns the output as UTF-8 bytes.
    function Execute: AnsiString; overload;
    /// Runs a script file.
    function Execute(AFileName: AnsiString): AnsiString; overload;
    /// The opening tag may be omitted. Code is not changed.
    function RunCode(ACode: AnsiString): AnsiString; overload;
    function RunCode(ACode: TStrings): string; overload;
    /// A declared variable, one the last run left, or else a new declared one.
    function VariableByName(AName: AnsiString): TPHPVariable;
    /// nil when unknown.
    function ConstantByName(AName: AnsiString): TPHPConstant;
    function AddConstant(const AName: AnsiString; const AValue: Variant): TPHPConstant;
    function AddVariable(const AName: AnsiString): TPHPVariable; overload;
    function AddVariable(const AName: AnsiString;
      const AValue: Variant): TPHPVariable; overload;
    procedure AddLibrary(PHPLibrary: TPHPLibrary);
    /// Appends name=value lines: the declared variables, then those that the
    /// last run created.
    procedure ListVariables(Target: TStrings);
    /// Makes $AName in scripts an object with the published properties and
    /// registered methods of AInstance. AName defaults to the component name.
    /// Instances that are not components must outlive the script.
    procedure AddObjectInstance(AInstance: TPersistent; const AName: AnsiString = '');
    procedure RemoveObjectInstance(const AName: AnsiString);
    /// Returns at once; needs a Threaded engine. OnExecuted fires on the main
    /// thread. Scripts of all engines run one after another. A failure to run
    /// is reported in Errors. Console programs must call CheckSynchronize.
    procedure ExecuteAsync;
    /// True from ExecuteAsync until just before OnExecuted.
    property Running: Boolean read GetRunning;
    /// True while a background run still has to finish before a shutdown.
    property WaitForShutdown: Boolean read FWaitForShutdown;
    property EngineActive: Boolean read GetEngineActive;
    /// Compiles Code without running it; messages are in Output.
    function CheckSyntax: Boolean;
    property RawOutput: RawByteString read FRawOutput;
    property Output: string read GetOutput;
    property Succeeded: Boolean read FSucceeded;
    /// Of the last run or CheckSyntax, in the order they occurred.
    property Errors: TPhpErrors read FErrors;
  published
    property Engine: TPhpEngine read FEngine write SetEngine;
    property Code: TStrings read FCode write SetCode;
    /// Used to start an inactive engine, or passed to the process backend.
    property IniPath: string read FIniPath write FIniPath;
    /// Override php.ini for each run of this script.
    property Options: TPhpOptions read FOptions write SetOptions;
    property MaxInputTime: Integer read FMaxInputTime write FMaxInputTime default 0;
    /// Collect errors into Errors and OnScriptError instead of the output.
    property HandleErrors: Boolean read FHandleErrors write FHandleErrors default True;
    /// False: variables are put into $_GET and $_REQUEST.
    property RegisterGlobals: Boolean read FRegisterGlobals write FRegisterGlobals default True;
    property HTMLErrors: Boolean read FHtmlErrors write FHtmlErrors default False;
    property DLLFolder: string read FDllFolder write FDllFolder;
    property ReportDLLError: Boolean read FReportDllError write FReportDllError default True;
    property OnEngineStartup: TNotifyEvent read FOnEngineStartup write FOnEngineStartup;
    property OnEngineShutdown: TNotifyEvent read FOnEngineShutdown write FOnEngineShutdown;
    property OnExecuted: TNotifyEvent read FOnExecuted write FOnExecuted;
    property OnScriptError: TPHPErrorEvent read FOnScriptError write FOnScriptError;
    property OnLogMessage: TPHPLogMessage read FOnLogMessage write FOnLogMessage;
    property Libraries: TPhpLibraryRefs read FLibraries write SetLibraries;
    property Constants: TPHPConstants read FConstants write SetConstants;
    property ConstantCount: Integer read GetConstantCount;
    property Variables: TPHPVariables read FVariables write SetVariables;
    property VariableCount: Integer read GetVariableCount;
  end;

implementation

uses
  PhpExt.Embed.Script, PhpExt.Embed.ContextRuntime, PhpExt.Embed.EmbedError,
  PhpExt.Components.Settings, PhpExt.Components.VariableScanner,
  PhpExt.Components.ObjectTable, PhpExt.Components.ObjectCall,
  PhpExt.Components.ObjectPrelude, PhpExt.Embed.TempFile,
  PhpExt.Thread.BackgroundRuntime,
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};

function FromUtf8(const Value: RawByteString): string;
begin
{$IFDEF FPC}
  Result := string(AnsiString(Value)); { LCL strings are UTF-8 }
{$ELSE}
  Result := UTF8ToString(Value);
{$ENDIF}
end;

constructor TPhpScript.Create(AOwner: TComponent);
begin
  inherited;
  FCode := TStringList.Create;
  FVariables := TPHPVariables.Create(Self);
  FResults := TPHPVariables.Create(Self);
  FConstants := TPHPConstants.Create(Self);
  FLibraries := TPhpLibraryRefs.Create(Self, LibraryAssigned);
  FOptions := TPhpOptions.Create;
  FObjects := TStringList.Create;
  FHandleErrors := True;
  FRegisterGlobals := True;
  FReportDllError := True;
end;

destructor TPhpScript.Destroy;
begin
  if FRun <> nil then
    FRun.Detach;
  if FEngine <> nil then
    FEngine.Detach(Self);
  FOptions.Free;
  FObjects.Free;
  FLibraries.Free;
  FConstants.Free;
  FResults.Free;
  FVariables.Free;
  FCode.Free;
  inherited;
end;

procedure TPhpScript.LibraryAssigned(Value: TPHPLibrary);
begin
  Value.FreeNotification(Self);
  if (FEngine <> nil) and not (csLoading in ComponentState) then
    FEngine.AddLibrary(Value);
end;

procedure TPhpScript.SetEngine(Value: TPhpEngine);
begin
  if FEngine = Value then
    Exit;
  if FEngine <> nil then
  begin
    FEngine.Detach(Self);
    FEngine.RemoveFreeNotification(Self);
  end;
  FEngine := Value;
  if FEngine <> nil then
  begin
    FEngine.FreeNotification(Self);
    FEngine.Attach(Self);
  end;
end;

procedure TPhpScript.Notification(AComponent: TComponent; Operation: TOperation);
var
  I: Integer;
begin
  inherited;
  if Operation <> opRemove then
    Exit;
  if AComponent = FEngine then
    FEngine := nil;
  if FLibraries <> nil then
    for I := 0 to FLibraries.Count - 1 do
      if FLibraries[I].Target = AComponent then
        FLibraries[I].Target := nil;
end;

procedure TPhpScript.EngineStarted;
begin
  if Assigned(FOnEngineStartup) then
    FOnEngineStartup(Self);
end;

procedure TPhpScript.EngineStopped;
begin
  if Assigned(FOnEngineShutdown) and not (csDestroying in ComponentState) then
    FOnEngineShutdown(Self);
end;

procedure TPhpScript.CollectLibraries(List: TList);
var
  I: Integer;
begin
  for I := 0 to FLibraries.Count - 1 do
    if (FLibraries[I].Target <> nil) and (List.IndexOf(FLibraries[I].Target) < 0) then
      List.Add(FLibraries[I].Target);
end;

procedure TPhpScript.AddLibrary(PHPLibrary: TPHPLibrary);
begin
  if PHPLibrary = nil then
    raise EPhpEmbed.Create('A library is required');
  if FEngine <> nil then
    FEngine.AddLibrary(PHPLibrary); { raises when it is too late }
  FLibraries.Add.Target := PHPLibrary;
end;

procedure TPhpScript.ListVariables(Target: TStrings);

  procedure Append(Source: TPHPVariables);
  var
    I: Integer;
  begin
    for I := 0 to Source.Count - 1 do
      Target.Add(Source[I].Name + '=' + Source[I].Value);
  end;

begin
  Append(FVariables);
  Append(FResults);
end;

function TPhpScript.NeedsObjects: Boolean;
begin
  Result := FObjects.Count > 0;
end;

procedure TPhpScript.AddObjectInstance(AInstance: TPersistent;
  const AName: AnsiString);
var
  Name: string;
begin
  if AInstance = nil then
    raise EPhpEmbed.Create('An instance is required');
  Name := string(AName);
  if (Name = '') and (AInstance is TComponent) then
    Name := TComponent(AInstance).Name;
  if not IsValidVariableName(Name) then
    raise EPhpEmbed.CreateFmt('"%s" is not a usable object name', [Name]);
  if (FEngine <> nil) and FEngine.Active and not FEngine.HasObjects then
    raise EPhpEmbed.Create(
      'Set Engine.ObjectBridge or add objects before the engine is active');
  RemoveObjectInstance(AnsiString(Name));
  FObjects.AddObject(Name, TObject(NativeInt(PhpObjects.Add(AInstance))));
end;

procedure TPhpScript.RemoveObjectInstance(const AName: AnsiString);
var
  I: Integer;
begin
  for I := FObjects.Count - 1 downto 0 do
    if FObjects[I] = string(AName) then { case sensitive, like PHP }
      FObjects.Delete(I);
end;

procedure TPhpScript.SetCode(Value: TStrings);
begin
  FCode.Assign(Value);
end;

procedure TPhpScript.SetVariables(Value: TPHPVariables);
begin
  FVariables.Assign(Value);
end;

procedure TPhpScript.SetConstants(Value: TPHPConstants);
begin
  FConstants.Assign(Value);
end;

procedure TPhpScript.SetLibraries(Value: TPhpLibraryRefs);
begin
  FLibraries.Assign(Value);
end;

procedure TPhpScript.SetOptions(Value: TPhpOptions);
begin
  FOptions.Assign(Value);
end;

function TPhpScript.GetOutput: string;
begin
  Result := FromUtf8(FRawOutput);
end;

function TPhpScript.GetRunning: Boolean;
begin
  Result := FRun <> nil;
end;

function TPhpScript.GetEngineActive: Boolean;
begin
  Result := (FEngine <> nil) and FEngine.Active;
end;

function TPhpScript.GetConstantCount: Integer;
begin
  Result := FConstants.Count;
end;

function TPhpScript.GetVariableCount: Integer;
begin
  Result := FVariables.Count;
end;

function TPhpScript.VariableByName(AName: AnsiString): TPHPVariable;
begin
  Result := FVariables.ByName(string(AName));
  if Result = nil then
    Result := FResults.ByName(string(AName));
  if Result = nil then
  begin
    Result := FVariables.Add;
    Result.Name := string(AName);
  end;
end;

function TPhpScript.ConstantByName(AName: AnsiString): TPHPConstant;
begin
  Result := FConstants.ByName(string(AName));
end;

function TPhpScript.AddConstant(const AName: AnsiString;
  const AValue: Variant): TPHPConstant;
begin
  Result := ConstantByName(AName);
  if Result = nil then
    Result := FConstants.Add;
  Result.Name := string(AName);
  Result.SetVariant(AValue);
end;

function TPhpScript.AddVariable(const AName: AnsiString): TPHPVariable;
begin
  Result := FVariables.ByName(string(AName));
  if Result = nil then
  begin
    Result := FVariables.Add;
    Result.Name := string(AName);
  end;
end;

function TPhpScript.AddVariable(const AName: AnsiString;
  const AValue: Variant): TPHPVariable;
begin
  Result := AddVariable(AName);
  Result.SetVariant(AValue);
end;

{ False only when the engine could not start and ReportDLLError is off. }
function TPhpScript.CheckReady: Boolean;
begin
  if Running then
    raise EPhpEmbed.Create('The script is still running');
  if InPhpObjectCall then
    raise EPhpEmbed.Create('Scripts cannot run while a script uses an object');
  if FEngine = nil then
    raise EPhpEmbed.Create('An active TPhpEngine is required');
  if not FEngine.Active and ((FDllFolder <> '') or (FIniPath <> '')) then
  begin
    if FDllFolder <> '' then
      FEngine.DLLFolder := FDllFolder;
    if FIniPath <> '' then
      FEngine.IniPath := FIniPath;
    try
      FEngine.Active := True;
    except
      if FReportDllError then
        raise;
    end;
    if not FEngine.Active and not FReportDllError then
      Exit(False);
  end;
  if not FEngine.Active then
    raise EPhpEmbed.Create('An active TPhpEngine is required');
  if NeedsObjects and not FEngine.HasObjects then
    raise EPhpEmbed.Create(
      'Set Engine.ObjectBridge or add objects before the engine is active');
  Result := True;
end;

function TPhpScript.BuildContext(const Code: RawByteString): TPhpRunContext;
var
  I: Integer;
  Item: TPHPVariable;
  Native: IPhpContextRuntime;
begin
  if (FIniPath <> '') and Supports(FEngine.Runtime, IPhpContextRuntime, Native) and
     Native.NativeValues and ((FEngine.IniPath = '') or
     not SameFileName(ExpandFileName(FIniPath), ExpandFileName(FEngine.IniPath))) then
    raise EPhpEmbed.Create('PHP already runs: set IniPath before the engine is active');
  { a value assigned to a variable of the last run declares it }
  for I := FResults.Count - 1 downto 0 do
    if FResults[I].Modified and (FVariables.ByName(FResults[I].Name) = nil) then
      FResults[I].Collection := FVariables;
  Result := TPhpRunContext.Create;
  try
    Result.IniPath := FIniPath;
    Result.RegisterGlobals := FRegisterGlobals;
    FOptions.Collect(Result.Settings);
    if FMaxInputTime > 0 then
      AddSetting(Result.Settings, 'max_input_time', IntToStr(FMaxInputTime));
    if FHtmlErrors then
      AddSetting(Result.Settings, 'html_errors', '1');
    for I := 0 to FConstants.Count - 1 do
      with FConstants[I].Named do
        AddNamed(Result.Constants, Name, Value, Assigned);
    for I := 0 to FVariables.Count - 1 do
    begin
      Item := FVariables[I];
      if not IsValidVariableName(Item.Name) then
        raise EPhpEmbed.CreateFmt('Invalid variable name: %s', [Item.Name]);
      with Item.Named do
      begin
        AddNamed(Result.Variables, Name, Value, Assigned);
        Result.Want(Name);
      end;
    end;
    WantVariables(Code, Result);
  except
    Result.Free;
    raise;
  end;
end;

procedure TPhpScript.Store(const Outcome: TPhpRunResult; Context: TPhpRunContext);
var
  I: Integer;
  Item: TPHPVariable;
  Error: TPhpError;
begin
  FRawOutput := Outcome.Output;
  FErrors := Outcome.Errors;
  FSucceeded := Outcome.Success;
  if Context <> nil then
  begin
    FResults.Clear;
    for I := 0 to High(Context.Results) do
    begin
      Item := FVariables.ByName(string(Context.Results[I].Name));
      if Item = nil then
      begin
        Item := FResults.Add;
        Item.Name := string(Context.Results[I].Name);
      end;
      Item.Load(Context.Results[I].Value);
    end;
  end;
  if Assigned(FOnScriptError) then
    for Error in Outcome.Errors do
      FOnScriptError(Self, Error.Message, ErrorTypeOf(Error), Error.FileName, Error.Line);
  if Assigned(FOnLogMessage) then
    for I := 0 to High(Outcome.LogMessages) do
      FOnLogMessage(Self, FromUtf8(Outcome.LogMessages[I]));
end;

{ FileName = '' runs Code. }
procedure TPhpScript.Run(const FileName: string; const Code: RawByteString);
var
  Context: TPhpRunContext;
  UserFile: string;
  Outcome: TPhpRunResult;
begin
  FRawOutput := '';
  FErrors := nil;
  FSucceeded := False;
  if not CheckReady then
    Exit;
  if Length(Code) > MaxScriptBytes then
    raise EPhpEmbed.Create('Script is too large');
  Context := BuildContext(Code);
  try
    UserFile := FileName;
    if FileName = '' then
      UserFile := CreatePrivateFile(Code);
    try
      Outcome := RunScriptFile(FEngine.Runtime, UserFile, nil,
        ObjectPrelude(FObjects), Context,
        FHandleErrors);
    finally
      if FileName = '' then
        DeleteFile(UserFile);
    end;
    Store(Outcome, Context);
  finally
    Context.Free;
  end;
  if Assigned(FOnExecuted) then
    FOnExecuted(Self);
end;

function TPhpScript.Execute: AnsiString;
begin
  Run('', UTF8Encode(FCode.Text));
  Result := AnsiString(FRawOutput);
end;

function TPhpScript.Execute(AFileName: AnsiString): AnsiString;
var
  Name: string;
  Source: TFileStream;
  Code: RawByteString;
begin
  Name := ExpandFileName(string(AFileName));
  if not FileExists(Name) then
    raise EPhpEmbed.Create('The script file does not exist');
  Source := TFileStream.Create(Name, fmOpenRead or fmShareDenyWrite);
  try
    if Source.Size > MaxScriptBytes then
      raise EPhpEmbed.Create('Script is too large');
    Code := '';
    SetLength(Code, Integer(Source.Size));
    if Code <> '' then
      Source.ReadBuffer(Code[1], Length(Code));
  finally
    Source.Free;
  end;
  Run(Name, Code);
  Result := AnsiString(FRawOutput);
end;

function WithTag(const Code: RawByteString): RawByteString;
begin
  if Pos(RawByteString('<?'), Code) = 0 then
    Result := '<?php ' + Code
  else
    Result := Code;
end;

function TPhpScript.RunCode(ACode: AnsiString): AnsiString;
begin
  Run('', WithTag(RawByteString(ACode)));
  Result := AnsiString(FRawOutput);
end;

function TPhpScript.RunCode(ACode: TStrings): string;
begin
  Run('', WithTag(UTF8Encode(ACode.Text)));
  Result := Output;
end;

function TPhpScript.CheckSyntax: Boolean;
var
  Outcome: TPhpRunResult;
begin
  if not CheckReady then
    Exit(False);
  Outcome := CheckScript(FEngine.Runtime, UTF8Encode(FCode.Text));
  Store(Outcome, nil);
  Result := Outcome.Success;
end;

procedure TPhpScript.ExecuteAsync;
var
  Background: IPhpBackgroundRuntime;
  Code: RawByteString;
begin
  if not CheckReady then
    Exit;
  if not Supports(FEngine.Runtime, IPhpBackgroundRuntime, Background) then
    raise EPhpEmbed.Create('ExecuteAsync needs a Threaded engine');
  Code := UTF8Encode(FCode.Text);
  { the run owns the context; bad names are rejected here, not later }
  FRun := TPhpBackgroundRun.Create(Background, Code, BuildContext(Code),
    ObjectPrelude(FObjects), FHandleErrors, RunFinished);
  try
    FWaitForShutdown := True;
    FRun.Start;
  except
    FWaitForShutdown := False;
    FreeAndNil(FRun);
    raise;
  end;
end;

procedure TPhpScript.RunFinished(const Outcome: TPhpRunResult;
  Context: TPhpRunContext);
begin
  FRun := nil; { it frees itself }
  FWaitForShutdown := False;
  if (FEngine <> nil) and (csDestroying in FEngine.ComponentState) then
    Exit;
  Store(Outcome, Context);
  if Assigned(FOnExecuted) then
    FOnExecuted(Self);
end;

end.
