/// The process-wide PHP instance with its own minimal SAPI. PHP 8.1 - 8.6.
unit PhpExt.Engine.Host;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Contracts, PhpExt.Engine.Api, PhpExt.Engine.Bailout,
  PhpExt.Engine.PhpHost, PhpExt.Embed.HostModule;

const
  MaxOutputBytes = 32 * 1024 * 1024;

/// All engines share one host. PHP cannot be restarted once it was released.
/// Settings are php.ini lines; they can only be chosen when PHP starts.
function AcquirePhpHost(const LibraryPath: string;
  const Settings: RawByteString = '';
  const Module: IPhpHostModule = nil;
  const IniPath: string = ''): IPhpHost;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  {$IFNDEF FPC}System.Math{$ELSE}Math{$ENDIF},
  PhpExt.Embed.EmbedError;

const
  { offsets in zend_executor_globals, measured on NTS builds }
  BailoutOffset = 416;
  ExitStatusOffset81 = 428; { 8.1 - 8.4 }
  ExitStatusOffset85 = 448; { 8.5 - 8.6 }
  { field indexes (pointer sized) in sapi_module_struct }
  SfName = 0;
  SfPrettyName = 1;
  SfUbWrite = 6;
  SfFlush = 7;
  SfSapiError = 10;
  SfSendHeaders = 12;
  SfSendHeader = 13;
  SfReadCookies = 15;
  SfLogMessage = 17;
  SfIniPathOverride = 20;
  { zend_executor_globals: symbol_table precedes included_files and bailout }
  SymbolTableOffset = 304;
  MaxLogMessages = 1000;
  SfIniEntries = 32; { offset 256, equal for 8.0 - 8.4 }
  SapiSlots = 128; { larger than the struct }

type
  TPhpSapiHost = class(TInterfacedObject, IPhpHost)
  private
    FApi: TZendApi;
    FPath: string;
    FIniPath: UTF8String;
    FSettings, FIniEntries: RawByteString;
    FModule: array[0..SapiSlots - 1] of Pointer;
    FThread: {$IFDEF FPC}TThreadID{$ELSE}Cardinal{$ENDIF};
    FRunning, FBusy: Boolean;
    FExitStatusOffset: Integer;
    FHostModule: IPhpHostModule;
    FModuleEntry: Pointer;
    function Execute(Body, Cleanup: TZendProc; Data: Pointer): TPhpRunResult;
    procedure CheckVersion;
    procedure Start;
    procedure BeginRequest;
    function Globals: PByte;
    function CurrentThread: {$IFDEF FPC}TThreadID{$ELSE}Cardinal{$ENDIF};
  public
    constructor Create(const LibraryPath: string; const Settings: RawByteString;
      const Module: IPhpHostModule; const IniPath: string);
    destructor Destroy; override;
    function Api: TZendApi;
    function SymbolTable: Pointer;
    function Run(Body, Cleanup: TZendProc; Data: Pointer): TPhpRunResult;
  end;

var
  GHost: Pointer = nil; { weak reference to the running host }
  GStarted: Boolean = False;
  GOutput: TMemoryStream = nil;
  GLog: array of RawByteString;

{ ---- SAPI callbacks: nothing may unwind into C ---- }

function WriteCallback(Text: PAnsiChar; Len: NativeUInt): NativeUInt; cdecl;
var
  Room: Int64;
begin
  Result := Len;
  try
    Room := MaxOutputBytes - GOutput.Size;
    if Int64(Len) < Room then
      Room := Int64(Len);
    if Room > 0 then
      GOutput.WriteBuffer(Text^, Integer(Room));
  except
    { the output is truncated }
  end;
end;

procedure LogCallback(Message: PAnsiChar; SyslogType: Integer); cdecl;
begin
  try
    if Length(GLog) < MaxLogMessages then
    begin
      SetLength(GLog, Length(GLog) + 1);
      GLog[High(GLog)] := RawByteString(AnsiString(Message));
    end;
  except
    { the message is lost }
  end;
end;

procedure IgnoreCallback; cdecl;
begin
end;

function HeadersSentCallback(Headers: Pointer): Integer; cdecl;
begin
  Result := 1; { SAPI_HEADER_SENT_SUCCESSFULLY }
end;

function NoCookiesCallback: PAnsiChar; cdecl;
begin
  Result := nil;
end;

constructor TPhpSapiHost.Create(const LibraryPath: string;
  const Settings: RawByteString; const Module: IPhpHostModule;
  const IniPath: string);
begin
  inherited Create;
  if GStarted then
    raise EPhpEmbed.Create('PHP can be started only once per process');
  FPath := ExpandFileName(LibraryPath);
  FSettings := Settings;
  if IniPath <> '' then
    FIniPath := UTF8Encode(ExpandFileName(IniPath));
  { max_input_time=-1 makes request startup arm max_execution_time for eval }
  FIniEntries := 'display_errors=1'#10'display_startup_errors=1'#10 +
    'html_errors=0'#10'log_errors=0'#10'max_input_time=-1'#10 +
    { web requests: here, because limits can disable ini_set }
    'session.use_strict_mode=1'#10;
  FIniEntries := FIniEntries + Settings;
  LoadZendApi(LibraryPath, FApi);
  if Module <> nil then
  begin
    if not Assigned(FApi.VersionId) then
      raise EPhpEmbed.Create('Host functions need PHP 8.3 or later');
    FHostModule := Module;
    FModuleEntry := Module.ModuleEntry(FApi.VersionId(), Assigned(FApi.TsrmGetCache));
  end;
  Start;
end;

procedure TPhpSapiHost.CheckVersion;
var
  Text: string;
begin
  Text := string(AnsiString(FApi.Version()));
  { Zend 4.N is PHP 8.N; only the layouts that were measured are accepted }
  if (Pos('Zend Engine v4.5.', Text) + Pos('Zend Engine v4.6.', Text)) > 0 then
    FExitStatusOffset := ExitStatusOffset85
  else if (Pos('Zend Engine v4.1.', Text) + Pos('Zend Engine v4.2.', Text) +
      Pos('Zend Engine v4.3.', Text) + Pos('Zend Engine v4.4.', Text)) > 0 then
    FExitStatusOffset := ExitStatusOffset81
  else
    raise EPhpEmbed.Create('Only PHP 8.1 to 8.6 is supported');
end;

procedure TPhpSapiHost.Start;
begin
  { Delphi and the LCL may unmask FPU exceptions that PHP does not expect }
  SetExceptionMask([exInvalidOp, exDenormalized, exZeroDivide,
    exOverflow, exUnderflow, exPrecision]);
  GStarted := True;
  FThread := CurrentThread;
  if Assigned(FApi.TsrmStartup) then
    FApi.TsrmStartup();
  if Assigned(FApi.SignalStartup) then
    FApi.SignalStartup();

  FModule[SfName] := PAnsiChar('phpdelphi');
  FModule[SfPrettyName] := PAnsiChar('Object Pascal host');
  FModule[SfUbWrite] := @WriteCallback;
  FModule[SfFlush] := @IgnoreCallback;
  FModule[SfSapiError] := @IgnoreCallback;
  FModule[SfSendHeaders] := @HeadersSentCallback;
  FModule[SfSendHeader] := @IgnoreCallback;
  FModule[SfReadCookies] := @NoCookiesCallback;
  FModule[SfLogMessage] := @LogCallback;
  if FIniPath <> '' then
    FModule[SfIniPathOverride] := PAnsiChar(FIniPath);

  FApi.SapiStartup(@FModule);
  FModule[SfIniEntries] := PAnsiChar(FIniEntries); { sapi_startup clears it }
  { the count is read by PHP 8.1 only and ignored by later versions }
  if FApi.ModuleStartup(@FModule, FModuleEntry, Ord(FModuleEntry <> nil)) <> 0 then
    raise EPhpEmbed.Create('PHP module startup failed');
  CheckVersion; { the version string exists only after startup }
  BeginRequest;
end;

function TPhpSapiHost.Globals: PByte;
begin
  if Assigned(FApi.TsrmGetCache) then
    Result := PByte(FApi.TsrmGetCache()) + FApi.ExecutorGlobalsOffset^
  else
    Result := FApi.ExecutorGlobals;
end;

function TPhpSapiHost.CurrentThread: {$IFDEF FPC}TThreadID{$ELSE}Cardinal{$ENDIF};
begin
  Result := {$IFDEF FPC}GetCurrentThreadId{$ELSE}TThread.CurrentThread.ThreadID{$ENDIF};
end;

procedure TPhpSapiHost.BeginRequest;
begin
  FRunning := FApi.RequestStartup() = 0;
  if not FRunning then
    raise EPhpEmbed.Create('PHP request startup failed');
  zend_bind(FApi, PPointer(Globals + BailoutOffset));
  { request startup does not reset the status left by the previous script }
  PInteger(Globals + FExitStatusOffset)^ := 0;
  GOutput.Clear;
end;

destructor TPhpSapiHost.Destroy;
begin
  if GHost = Pointer(IPhpHost(Self)) then
    GHost := nil;
  if FRunning then
  begin
    FApi.RequestShutdown(nil);
    FApi.ModuleShutdown;
    FApi.SapiShutdown;
    if Assigned(FApi.TsrmShutdown) then
      FApi.TsrmShutdown;
  end;
  inherited;
end;

function TPhpSapiHost.Api: TZendApi;
begin
  Result := FApi;
end;

function TPhpSapiHost.SymbolTable: Pointer;
begin
  Result := Globals + SymbolTableOffset;
end;

function TPhpSapiHost.Run(Body, Cleanup: TZendProc; Data: Pointer): TPhpRunResult;
begin
  { a callback into the application must not end the request it runs in }
  if FBusy then
    raise EPhpEmbed.Create('PHP is already running a script');
  FBusy := True;
  try
    Result := Execute(Body, Cleanup, Data);
  finally
    FBusy := False;
  end;
end;

function TPhpSapiHost.Execute(Body, Cleanup: TZendProc; Data: Pointer): TPhpRunResult;
var
  Frame: TZendFrame;
  Index: Integer;
begin
  if CurrentThread <> FThread then
    raise EPhpEmbed.Create('PHP must be used from the thread that started it');
  if not FRunning then
    raise EPhpEmbed.Create('PHP is not running');
  GOutput.Clear;
  GLog := nil;
  Result.Errors := nil;
  Result.ErrorsCollected := False;
  Result.Success := zend_first_try(Frame, Body, Data);
  zend_end_try(Frame);
  Result.Success := Result.Success and (PInteger(Globals + FExitStatusOffset)^ = 0);
  if Assigned(Cleanup) then
  begin
    zend_first_try(Frame, Cleanup, Data);
    zend_end_try(Frame);
  end;
  FApi.RequestShutdown(nil); { flushes buffers and runs destructors }
  SetLength(Result.Output, Integer(GOutput.Size));
  if GOutput.Size > 0 then
    Move(GOutput.Memory^, Result.Output[1], Integer(GOutput.Size));
  SetLength(Result.LogMessages, Length(GLog));
  for Index := 0 to High(GLog) do
    Result.LogMessages[Index] := GLog[Index];
  BeginRequest;
end;

function AcquirePhpHost(const LibraryPath: string;
  const Settings: RawByteString; const Module: IPhpHostModule;
  const IniPath: string): IPhpHost;
var
  Host: TPhpSapiHost;
begin
  if GHost <> nil then
  begin
    Result := IPhpHost(GHost);
    if not SameFileName(TPhpSapiHost(Result as TObject).FPath,
      ExpandFileName(LibraryPath)) then
      raise EPhpEmbed.Create('Another PHP library is already running');
    if TPhpSapiHost(Result as TObject).FSettings <> Settings then
      raise EPhpEmbed.Create('PHP is already running with other settings');
    if (IniPath <> '') and (TPhpSapiHost(Result as TObject).FIniPath <>
      UTF8Encode(ExpandFileName(IniPath))) then
      raise EPhpEmbed.Create('PHP is already running with another php.ini');
    if (Module <> nil) and (TPhpSapiHost(Result as TObject).FHostModule <> Module) then
      raise EPhpEmbed.Create('Host functions must be given to the first engine');
    Exit;
  end;
  Host := TPhpSapiHost.Create(LibraryPath, Settings, Module, IniPath);
  Result := Host;
  GHost := Pointer(Result);
end;

initialization
  GOutput := TMemoryStream.Create;

finalization
  GOutput.Free;

end.
