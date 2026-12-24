/// TPhpScript runs source text or files on a TPhpEngine.
unit PhpExt.Components.Script;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Contracts, PhpExt.Embed.Context, PhpExt.Embed.Errors,
  PhpExt.Components.Engine, PhpExt.Components.BackgroundRun,
  PhpExt.Components.Options, PhpExt.Components.Values,
  PhpExt.Components.Libraries;

type
  TPHPErrorType = (etError, etWarning, etParse, etNotice, etCoreError,
    etCoreWarning, etCompileError, etCompileWarning, etUserError,
    etUserWarning, etUserNotice, etUnknown);

  TPHPErrorEvent = procedure(Sender: TObject; AText: string;
    AType: TPHPErrorType; AFileName: string; ALineNo: Integer) of object;
  TPHPLogMessage = procedure(Sender: TObject; AText: string) of object;

  TPhpLibraryRef = class(TCollectionItem)
  private
    FLibrary: TPHPLibrary;
    procedure SetLibrary(Value: TPHPLibrary);
  published
    property Target: TPHPLibrary read FLibrary write SetLibrary;
  end;

  TPhpLibraryRefs = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TPhpLibraryRef;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TPhpLibraryRef;
    property Items[Index: Integer]: TPhpLibraryRef read GetItem; default;
  end;

  TPhpScript = class(TPhpEngineClient)
  private
    FEngine: TPhpEngine;
    FCode: TStrings;
    FVariables, FResults: TPHPVariables;
    FConstants: TPHPConstants;
    FLibraries: TPhpLibraryRefs;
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
    procedure EngineStarted; override;
    procedure EngineStopped; override;
    procedure CollectLibraries(List: TList); override;
  public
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
  PhpExt.Embed.Script, PhpExt.Embed.EmbedError, PhpExt.Embed.TempFile,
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

function ErrorType(const Error: TPhpError): TPHPErrorType;
const
  Names: array[TPHPErrorType] of string = ('E_ERROR', 'E_WARNING', 'E_PARSE',
    'E_NOTICE', 'E_CORE_ERROR', 'E_CORE_WARNING', 'E_COMPILE_ERROR',
    'E_COMPILE_WARNING', 'E_USER_ERROR', 'E_USER_WARNING', 'E_USER_NOTICE', '');
var
  Value: TPHPErrorType;
begin
  for Value := Low(TPHPErrorType) to Pred(etUnknown) do
    if Error.TypeName = Names[Value] then
      Exit(Value);
  if Error.Kind in [pekException, pekFatal] then
    Result := etError
  else
    Result := etUnknown;
end;

{ Every $name in the code, so that variables the script creates can be read. }
procedure WantVariables(const Code: RawByteString; Context: TPhpRunContext);
var
  I, Start: Integer;
  Name: RawByteString;
begin
  I := 1;
  while (I <= Length(Code)) and (Length(Context.Wanted) < 1000) do
  begin
    if Code[I] <> '$' then
    begin
      Inc(I);
      Continue;
    end;
    Inc(I);
    Start := I;
    while (I <= Length(Code)) and (Code[I] in ['a'..'z', 'A'..'Z', '0'..'9', '_']) do
      Inc(I);
    Name := Copy(Code, Start, I - Start);
    if (Name <> '') and IsValidVariableName(string(Name)) then
      Context.Want(Name);
  end;
end;

procedure TPhpLibraryRef.SetLibrary(Value: TPHPLibrary);
var
  Script: TPhpScript;
begin
  FLibrary := Value;
  if Value = nil then
    Exit;
  Script := TPhpScript(TPhpLibraryRefs(Collection).Owner);
  Value.FreeNotification(Script);
  if (Script.FEngine <> nil) and not (csLoading in Script.ComponentState) then
    Script.FEngine.AddLibrary(Value);
end;

constructor TPhpLibraryRefs.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TPhpLibraryRef);
end;

function TPhpLibraryRefs.Add: TPhpLibraryRef;
begin
  Result := TPhpLibraryRef(inherited Add);
end;

function TPhpLibraryRefs.GetItem(Index: Integer): TPhpLibraryRef;
begin
  Result := TPhpLibraryRef(inherited GetItem(Index));
end;

constructor TPhpScript.Create(AOwner: TComponent);
begin
  inherited;
  FCode := TStringList.Create;
  FVariables := TPHPVariables.Create(Self);
  FResults := TPHPVariables.Create(Self);
  FConstants := TPHPConstants.Create(Self);
  FLibraries := TPhpLibraryRefs.Create(Self);
  FOptions := TPhpOptions.Create;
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
  FLibraries.Free;
  FConstants.Free;
  FResults.Free;
  FVariables.Free;
  FCode.Free;
  inherited;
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
        AddNamed(Result.Constants, Name, Kind, Text);
    for I := 0 to FVariables.Count - 1 do
    begin
      Item := FVariables[I];
      if not IsValidVariableName(Item.Name) then
        raise EPhpEmbed.CreateFmt('Invalid variable name: %s', [Item.Name]);
      with Item.Named do
      begin
        AddNamed(Result.Variables, Name, Kind, Text);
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
      Item.Load(Context.Results[I].Kind, Context.Results[I].Text);
    end;
  end;
  if Assigned(FOnScriptError) then
    for Error in Outcome.Errors do
      FOnScriptError(Self, Error.Message, ErrorType(Error), Error.FileName, Error.Line);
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
      Outcome := RunScriptFile(FEngine.Runtime, UserFile, nil, '', Context,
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
    FHandleErrors, RunFinished);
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
