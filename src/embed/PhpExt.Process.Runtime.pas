/// IPhpRuntime that runs php (php.exe) for every script. It needs no embed SAPI,
/// works with official PHP builds, and a crashing script cannot harm the host.
unit PhpExt.Process.Runtime;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Contracts,
  PhpExt.Embed.PhpRuntime,
  PhpExt.Embed.Context, PhpExt.Embed.ContextRuntime;

const
  DefaultTimeoutMs = 30000;
  MaxProcessOutput = 32 * 1024 * 1024;

type
  TPhpProcessRuntime = class(TInterfacedObject, IPhpRuntime, IPhpContextRuntime)
  private
    FExecutable, FIniPath: string;
    FContext: TPhpRunContext;
    FTimeoutMs: Cardinal;
    FSettings: array of string;
    function Invoke(const Mode, FileName: string): TPhpRunResult;
  public
    /// Settings holds name=value php.ini lines; nil means none.
    constructor Create(const Executable: string; Settings: TStrings = nil;
      TimeoutMs: Cardinal = DefaultTimeoutMs; const IniPath: string = '');
    function NativeValues: Boolean;
    /// Not reentrant: the context belongs to the run in progress.
    function RunFileWith(const FileName: string;
      Context: TPhpRunContext): TPhpRunResult;
    function RunFile(const FileName: string): TPhpRunResult;
    function CheckSyntax(const FileName: string): TPhpRunResult;
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Process.Launcher, PhpExt.Embed.Errors,
  PhpExt.Embed.EmbedError;

constructor TPhpProcessRuntime.Create(const Executable: string;
  Settings: TStrings; TimeoutMs: Cardinal; const IniPath: string);
var
  I: Integer;
begin
  inherited Create;
  { an explicit existing path avoids search-path hijacking }
  if (ExtractFilePath(Executable) = '') or not FileExists(Executable) then
    raise EPhpEmbed.Create('The PHP executable path must name an existing file');
  if TimeoutMs = 0 then
    raise EPhpEmbed.Create('The timeout must be positive');
  FExecutable := ExpandFileName(Executable);
  FTimeoutMs := TimeoutMs;
  FIniPath := IniPath;
  if Settings <> nil then
    for I := 0 to Settings.Count - 1 do
      if Settings[I] <> '' then
      begin
        SetLength(FSettings, Length(FSettings) + 1);
        FSettings[High(FSettings)] := Settings[I];
      end;
end;

function TPhpProcessRuntime.NativeValues: Boolean;
begin
  Result := False;
end;

function TPhpProcessRuntime.RunFileWith(const FileName: string;
  Context: TPhpRunContext): TPhpRunResult;
begin
  FContext := Context;
  try
    Result := Invoke('-f', FileName);
  finally
    FContext := nil;
  end;
end;

function TPhpProcessRuntime.RunFile(const FileName: string): TPhpRunResult;
begin
  Result := Invoke('-f', FileName);
end;

function TPhpProcessRuntime.CheckSyntax(const FileName: string): TPhpRunResult;
begin
  Result := Invoke('-l', FileName);
end;

function TPhpProcessRuntime.Invoke(const Mode, FileName: string): TPhpRunResult;
var
  Args: array of string;
  Outcome: TProcessOutcome;

  procedure Add(const Value: string);
  begin
    { a line break would turn one -d setting into several }
    if (Pos(#10, Value) > 0) or (Pos(#13, Value) > 0) or (Pos(#0, Value) > 0) then
      raise EPhpEmbed.Create('A process argument must be a single line');
    SetLength(Args, Length(Args) + 1);
    Args[High(Args)] := Value;
  end;

var
  I: Integer;
  IniFile: string;
begin
  IniFile := FIniPath;
  if (FContext <> nil) and (FContext.IniPath <> '') then
    IniFile := FContext.IniPath;
  if IniFile <> '' then
  begin
    Add('-c');
    Add(ExpandFileName(IniFile));
  end;
  Add('-d');
  Add('display_errors=1');
  Add('-d');
  Add('log_errors=0');
  Add('-d');
  Add('session.use_strict_mode=1');
  for I := 0 to High(FSettings) do
  begin
    Add('-d');
    Add(FSettings[I]);
  end;
  if FContext <> nil then
    for I := 0 to High(FContext.Settings) do
    begin
      Add('-d');
    {$IFDEF FPC}
      Add(string(AnsiString(FContext.Settings[I].Name + '="' +
        FContext.Settings[I].Value.Str + '"')));
    {$ELSE}
      Add(UTF8ToString(FContext.Settings[I].Name + '="' +
        FContext.Settings[I].Value.Str + '"'));
    {$ENDIF}
    end;
  Add(Mode);
  Add(FileName);
  Outcome := RunProcess(FExecutable, Args, FTimeoutMs, MaxProcessOutput);
  Result.Output := Outcome.Output;
  Result.Success := (Outcome.ExitCode = 0) and not Outcome.TimedOut;
  Result.Errors := nil;
  Result.LogMessages := nil;
  Result.ErrorsCollected := False;
  if Outcome.TimedOut then
    AddPhpError(Result.Errors, NewPhpError(pekFatal, 'Timeout',
      'PHP script timed out', 'script.php', 0));
end;

end.
