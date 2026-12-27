/// Creates a new temporary file that only the current user can read.
unit PhpExt.Embed.TempFile;

{$I ../PhpExt.inc}

interface

function CreatePrivateFile(const Content: RawByteString): string;

/// Directory of the temporary scripts, created once, accessible to this user.
function ScriptDirectory: string;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
{$IFDEF MSWINDOWS}
  {$IFNDEF FPC}Winapi.Windows{$ELSE}Windows{$ENDIF},
{$ELSE}
  BaseUnix,
{$ENDIF}
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  {$IFNDEF FPC}System.SyncObjs{$ELSE}SyncObjs{$ENDIF},
  PhpExt.Embed.Contracts,
  PhpExt.Embed.EmbedError;

function TempDirectory: string;
{$IFDEF MSWINDOWS}
begin
{$IFNDEF FPC}
  Result := System.SysUtils.GetEnvironmentVariable('TEMP'); { per-user directory }
{$ELSE}
  Result := SysUtils.GetEnvironmentVariable('TEMP'); { per-user directory }
{$ENDIF}
  if Result = '' then
    raise EPhpEmbed.Create('TEMP is not set');
  Result := IncludeTrailingPathDelimiter(Result);
end;
{$ELSE}
begin
  Result := IncludeTrailingPathDelimiter(GetTempDir(False));
end;
{$ENDIF}

function NewName: string;
var
  Guid: TGUID;
begin
  if CreateGUID(Guid) <> 0 then
    raise EPhpEmbed.Create('Cannot create a file name');
  Result := 'php-' + Copy(GUIDToString(Guid), 2, 36);
end;

var
  GDirectory: string = '';
  GLock: TCriticalSection; { web server threads create files }

function ScriptDirectory: string;
var
  Name: string;
begin
  GLock.Enter;
  try
    if GDirectory = '' then
    begin
      Name := TempDirectory + NewName;
      { creation fails if the name exists, so nobody can prepare it for us }
      if {$IFDEF MSWINDOWS}not CreateDir(Name){$ELSE}FpMkdir(Name, &700) <> 0{$ENDIF} then
        raise EPhpEmbed.Create('Cannot create the script directory');
      GDirectory := IncludeTrailingPathDelimiter(Name);
    end;
    Result := GDirectory;
  finally
    GLock.Leave;
  end;
end;

{ Fails when the name already exists, so planted files and links are refused. }
function OpenExclusive(const Name: string): THandle;
begin
{$IFDEF MSWINDOWS}
  Result := CreateFile(PChar(Name), GENERIC_WRITE, 0, nil, CREATE_NEW,
    FILE_ATTRIBUTE_TEMPORARY, 0);
{$ELSE}
  Result := FpOpen(Name, O_WRONLY or O_CREAT or O_EXCL, &600);
{$ENDIF}
end;

function CreatePrivateFile(const Content: RawByteString): string;
var
  Written: Boolean;
  Handle: THandle;
  Stream: THandleStream;
begin
  Result := ScriptDirectory + NewName + '.php';
  Handle := OpenExclusive(Result);
  if Handle = THandle(-1) then
    raise EPhpEmbed.Create('Cannot create a temporary file');
  Written := False;
  try
    Stream := THandleStream.Create(Handle);
    try
      if Length(Content) > 0 then
        Stream.WriteBuffer(Content[1], Length(Content));
      Written := True;
    finally
      Stream.Free;
    end;
  finally
    FileClose(Handle);
    if not Written then
      {$IFNDEF FPC}System.{$ENDIF}SysUtils.DeleteFile(Result);
  end;
end;

initialization
  GLock := TCriticalSection.Create;

finalization
  if GDirectory <> '' then
    RemoveDir(ExcludeTrailingPathDelimiter(GDirectory)); { only when empty }
  GLock.Free;

end.
