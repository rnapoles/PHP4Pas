/// Finds libphp / php8*.dll or the php executable through PHP_LIB_PATH and PATH.
unit PhpExt.Embed.Locate;

{$I ../PhpExt.inc}

interface

/// Folder is searched first, then, with UseEnvironment, PHP_LIB_PATH (a file or
/// a list of folders) and PATH. Relative and empty entries are ignored. Returns '' if not found.
function LocatePhp(const Folder: string; Libraries, Executable,
  UseEnvironment: Boolean): string;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};

const
{$IFDEF MSWINDOWS}
  LibraryNames: array[0..1] of string = ('php8ts.dll', 'php8.dll');
  ExecutableName = 'php.exe';
{$ELSE}
  LibraryNames: array[0..8] of string = ('libphp.so', 'libphp8.so',
    'libphp8.6.so', 'libphp8.5.so', 'libphp8.4.so', 'libphp8.3.so',
    'libphp8.2.so', 'libphp8.1.so', 'libphp8.0.so');
  ExecutableName = 'php';
{$ENDIF}

function Env(const Name: string): string;
begin
  Result := {$IFNDEF FPC}System.{$ENDIF}SysUtils.GetEnvironmentVariable(Name);
end;

function IsAbsolute(const Path: string): Boolean;
begin
{$IFDEF MSWINDOWS}
  Result := (Copy(Path, 2, 2) = ':\') or (Copy(Path, 2, 2) = ':/') or
    (Copy(Path, 1, 2) = '\\');
{$ELSE}
  Result := Copy(Path, 1, 1) = '/';
{$ENDIF}
end;

function InFolder(const Folder, Name: string): string;
begin
  Result := IncludeTrailingPathDelimiter(Folder) + Name;
  if not FileExists(Result) then
    Result := '';
end;

function InList(List: string; const Name: string): string;
var
  Split: Integer;
  Folder: string;
begin
  Result := '';
  while (List <> '') and (Result = '') do
  begin
    Split := Pos(PathSep, List);
    if Split = 0 then
      Split := Length(List) + 1;
    Folder := Trim(Copy(List, 1, Split - 1));
    Delete(List, 1, Split);
    if IsAbsolute(Folder) then
      Result := InFolder(Folder, Name);
  end;
end;

function Search(const Folder, Name: string; UseEnvironment: Boolean): string;
begin
  Result := '';
  if Folder <> '' then
    Result := InFolder(Folder, Name);
  if (Result = '') and UseEnvironment then
    Result := InList(Env('PHP_LIB_PATH'), Name);
  if (Result = '') and UseEnvironment then
    Result := InList(Env('PATH'), Name);
end;

function LocatePhp(const Folder: string; Libraries, Executable,
  UseEnvironment: Boolean): string;
var
  Direct: string;
  I: Integer;
begin
  Result := '';
  Direct := Env('PHP_LIB_PATH');
  if UseEnvironment and (Folder = '') and IsAbsolute(Direct) and FileExists(Direct) then
    Exit(Direct);
  if Libraries then
    for I := Low(LibraryNames) to High(LibraryNames) do
    begin
      Result := Search(Folder, LibraryNames[I], UseEnvironment);
      if Result <> '' then
        Exit;
    end;
  if Executable then
    Result := Search(Folder, ExecutableName, UseEnvironment);
end;

end.
