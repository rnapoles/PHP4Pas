/// Creates a new temporary file that only the current user can read.
unit PhpExt.Embed.TempFile;

{$I ../PhpExt.inc}

interface

function CreatePrivateFile(const Content: RawByteString): string;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
{$IFDEF MSWINDOWS}
  {$IFNDEF FPC}Winapi.Windows{$ELSE}Windows{$ENDIF},
{$ELSE}
  BaseUnix,
{$ENDIF}
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Contracts;

function TempDirectory: string;
{$IFDEF MSWINDOWS}
begin
  Result := SysUtils.GetEnvironmentVariable('TEMP'); { per-user directory }
  if Result = '' then
    raise EPhpEmbed.Create('TEMP is not set');
  Result := IncludeTrailingPathDelimiter(Result);
end;
{$ELSE}
begin
  Result := IncludeTrailingPathDelimiter(GetTempDir(False));
end;
{$ENDIF}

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
  Guid: TGUID;
  Handle: THandle;
  Stream: THandleStream;
begin
  if CreateGUID(Guid) <> 0 then
    raise EPhpEmbed.Create('Cannot create a file name');
  Result := TempDirectory + 'php-' + Copy(GUIDToString(Guid), 2, 36) + '.php';
  Handle := OpenExclusive(Result);
  if Handle = THandle(-1) then
    raise EPhpEmbed.Create('Cannot create a temporary file');
  try
    Stream := THandleStream.Create(Handle);
    try
      if Length(Content) > 0 then
        Stream.WriteBuffer(Content[1], Length(Content));
    finally
      Stream.Free;
    end;
  finally
    FileClose(Handle);
  end;
end;

end.
