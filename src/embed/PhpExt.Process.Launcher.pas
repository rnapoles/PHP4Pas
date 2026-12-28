/// Runs a program, captures stdout and stderr together and enforces a timeout.
unit PhpExt.Process.Launcher;

{$I ../PhpExt.inc}

interface

type
  TProcessOutcome = record
    ExitCode: Integer;
    TimedOut: Boolean;
    Output: RawByteString;
  end;

/// No shell is involved. Output beyond MaxOutput bytes is read and discarded.
function RunProcess(const Executable: string; const Args: array of string;
  TimeoutMs: Cardinal; MaxOutput: Integer): TProcessOutcome;

/// Quotes one argument by the Windows C runtime rules.
function QuoteWindowsArgument(const Value: string): string;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
{$IFDEF FPC}
  Process;
{$ELSE}
  Winapi.Windows,
  PhpExt.Embed.EmbedError,
  PhpExt.Embed.Contracts;
{$ENDIF}

function QuoteWindowsArgument(const Value: string): string;
var
  I, Slashes: Integer;
begin
  if (Value <> '') and (Pos(' ', Value) = 0) and (Pos('"', Value) = 0) and
     (Pos(#9, Value) = 0) then
    Exit(Value);
  Result := '"';
  Slashes := 0;
  for I := 1 to Length(Value) do
  begin
    if Value[I] = '\' then
      Inc(Slashes)
    else
    begin
      { backslashes are special only in front of a quote }
      if Value[I] = '"' then
        Result := Result + StringOfChar('\', Slashes + 1);
      Slashes := 0;
    end;
    Result := Result + Value[I];
  end;
  Result := Result + StringOfChar('\', Slashes) + '"';
end;

procedure Collect(Target: TMemoryStream; const Buffer; Count, Limit: Integer);
var
  Room: Int64;
begin
  Room := Limit - Target.Size;
  if Count < Room then
    Room := Count;
  if Room > 0 then
    Target.WriteBuffer(Buffer, Integer(Room));
end;

function Contents(Source: TMemoryStream): RawByteString;
begin
  Result := '';
  SetLength(Result, Integer(Source.Size));
  if Source.Size > 0 then
    Move(Source.Memory^, Result[1], Integer(Source.Size));
end;

{$IFDEF FPC}
function RunProcess(const Executable: string; const Args: array of string;
  TimeoutMs: Cardinal; MaxOutput: Integer): TProcessOutcome;
var
  Child: TProcess;
  Captured: TMemoryStream;
  Buffer: array[0..8191] of Byte;
  Started: QWord;

  function Drain: Boolean;
  var
    Count: Integer;
  begin
    Result := Child.Output.NumBytesAvailable > 0;
    if not Result then
      Exit;
    Count := Child.Output.Read(Buffer, SizeOf(Buffer));
    Collect(Captured, Buffer, Count, MaxOutput);
  end;

var
  I: Integer;
begin
  Result.TimedOut := False;
  Captured := nil;
  Child := TProcess.Create(nil);
  try
    Captured := TMemoryStream.Create;
    Child.Executable := Executable;
    for I := 0 to High(Args) do
      { TProcess on Windows does not escape embedded quotes; it leaves an
        argument that already contains one untouched }
      Child.Parameters.Add({$IFDEF MSWINDOWS}QuoteWindowsArgument(Args[I]){$ELSE}Args[I]{$ENDIF});
    Child.Options := [poUsePipes, poStderrToOutPut, poNoConsole];
    Child.Execute;
    Child.CloseInput; { a script reading STDIN must not block }
    Started := GetTickCount64;
    while Child.Running do
    begin
      if GetTickCount64 - Started > TimeoutMs then
      begin
        Result.TimedOut := True;
        Child.Terminate(1);
        Child.WaitOnExit;
        Break;
      end;
      if not Drain then
        Sleep(2);
    end;
    while (Captured.Size < MaxOutput) and Drain do ;
    Result.ExitCode := Child.ExitCode;
    { a signal leaves ExitCode at 0 on Unix }
    {$IFDEF UNIX}
    if (Result.ExitCode = 0) and (Child.ExitStatus <> 0) then
      Result.ExitCode := -1;
    {$ENDIF}
    Result.Output := Contents(Captured);
  finally
    Captured.Free;
    Child.Free;
  end;
end;
{$ELSE}
function RunProcess(const Executable: string; const Args: array of string;
  TimeoutMs: Cardinal; MaxOutput: Integer): TProcessOutcome;
var
  Security: TSecurityAttributes;
  ReadEnd, WriteEnd, NullInput: THandle;
  Startup: TStartupInfo;
  Info: TProcessInformation;
  CommandLine: string;
  Captured: TMemoryStream;
  Buffer: array[0..8191] of Byte;
  Started: UInt64;
  Code: DWORD;
  I: Integer;

  function Drain: Boolean;
  var
    Available, Count: DWORD;
  begin
    Available := 0;
    Result := PeekNamedPipe(ReadEnd, nil, 0, nil, @Available, nil) and (Available > 0)
      and ReadFile(ReadEnd, Buffer, SizeOf(Buffer), Count, nil);
    if Result then
      Collect(Captured, Buffer, Count, MaxOutput);
  end;

begin
  Result.TimedOut := False;
  CommandLine := QuoteWindowsArgument(Executable);
  for I := 0 to High(Args) do
    CommandLine := CommandLine + ' ' + QuoteWindowsArgument(Args[I]);
  UniqueString(CommandLine); { CreateProcessW may modify the buffer }

  Security := Default(TSecurityAttributes);
  Security.nLength := SizeOf(Security);
  Security.bInheritHandle := True;
  Win32Check(CreatePipe(ReadEnd, WriteEnd, @Security, 0));
  NullInput := INVALID_HANDLE_VALUE;
  Captured := TMemoryStream.Create;
  try
    Win32Check(SetHandleInformation(ReadEnd, HANDLE_FLAG_INHERIT, 0));
    NullInput := CreateFile('NUL', GENERIC_READ, FILE_SHARE_READ, @Security,
      OPEN_EXISTING, 0, 0);
    Startup := Default(TStartupInfo);
    Startup.cb := SizeOf(Startup);
    Startup.dwFlags := STARTF_USESTDHANDLES;
    Startup.hStdInput := NullInput;
    Startup.hStdOutput := WriteEnd;
    Startup.hStdError := WriteEnd;
    if not CreateProcess(PChar(Executable), PChar(CommandLine), nil, nil, True,
      CREATE_NO_WINDOW, nil, nil, Startup, Info) then
      raise EPhpEmbed.Create('Cannot start PHP: ' + SysErrorMessage(GetLastError));
    CloseHandle(WriteEnd);
    WriteEnd := INVALID_HANDLE_VALUE;
    try
      Started := GetTickCount64;
      while WaitForSingleObject(Info.hProcess, 2) = WAIT_TIMEOUT do
      begin
        while Drain do
          if GetTickCount64 - Started > TimeoutMs then
            Break;
        if GetTickCount64 - Started > TimeoutMs then
        begin
          Result.TimedOut := True;
          TerminateProcess(Info.hProcess, 1);
          WaitForSingleObject(Info.hProcess, INFINITE);
          Break;
        end;
      end;
      while (Captured.Size < MaxOutput) and Drain do ;
      Win32Check(GetExitCodeProcess(Info.hProcess, Code));
      Result.ExitCode := Integer(Code and $7FFFFFFF);
      if (Code <> 0) and (Result.ExitCode = 0) then
        Result.ExitCode := -1;
      Result.Output := Contents(Captured);
    finally
      CloseHandle(Info.hThread);
      CloseHandle(Info.hProcess);
    end;
  finally
    Captured.Free;
    if NullInput <> INVALID_HANDLE_VALUE then
      CloseHandle(NullInput);
    if WriteEnd <> INVALID_HANDLE_VALUE then
      CloseHandle(WriteEnd);
    CloseHandle(ReadEnd);
  end;
end;
{$ENDIF}

end.
