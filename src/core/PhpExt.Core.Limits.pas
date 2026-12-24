/// Execution limits expressed as php.ini lines. Not a sandbox.
unit PhpExt.Core.Limits;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF};

type
  TScriptLimits = record
    TimeoutSeconds: Integer;      { 0 keeps the PHP default }
    MemoryLimitMB: Integer;       { 0 keeps the PHP default }
    OpenBaseDirs: array of string;
    DisabledFunctions: array of string;
    BlockProcesses: Boolean;      { disable functions that start programs }
    AllowScriptOverrides: Boolean; { leave ini_set() and set_time_limit() }
    class function None: TScriptLimits; static;
  end;

/// Appends the lines to Settings. ScriptDirectory is added to open_basedir
/// so that the host can still run its temporary scripts.
procedure AddLimitSettings(const Limits: TScriptLimits;
  const ScriptDirectory: string; Settings: TStrings);

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.Types, PhpExt.Core.Signature,
  PhpExt.Core.ExtensionError;

const
  ProcessFunctions = 'exec,shell_exec,system,passthru,popen,proc_open,pcntl_exec,pcntl_fork,dl';
  OverrideFunctions = 'set_time_limit,ini_set,ini_alter';

class function TScriptLimits.None: TScriptLimits;
begin
  Result.TimeoutSeconds := 0;
  Result.MemoryLimitMB := 0;
  Result.OpenBaseDirs := nil;
  Result.DisabledFunctions := nil;
  Result.BlockProcesses := False;
  Result.AllowScriptOverrides := False;
end;

procedure Join(var List: string; const Item: string; const Separator: Char);
begin
  if List <> '' then
    List := List + Separator;
  List := List + Item;
end;

{ A character that could end the ini value or add an entry is refused. }
function Directory(const Path: string): string;
begin
  if (Path = '') or (Pos('"', Path) > 0) or (Pos(#10, Path) > 0) or
     (Pos(#13, Path) > 0) or (Pos(#0, Path) > 0) or (Pos(PathSep, Path) > 0) then
    raise EPhpExtension.Create('Invalid open_basedir directory');
  { the trailing separator stops /srv/app from also allowing /srv/app2 }
  Result := IncludeTrailingPathDelimiter(ExpandFileName(Path));
  { a backslash before the closing quote would escape it }
  Result := StringReplace(Result, '\', '/', [rfReplaceAll]);
end;

function DisabledList(const Limits: TScriptLimits): string;
var
  Name: string;
begin
  Result := '';
  for Name in Limits.DisabledFunctions do
  begin
    if not IsValidPhpIdentifier(RawByteString(AnsiString(Name))) then
      raise EPhpExtension.Create('Invalid function name in DisabledFunctions');
    Join(Result, Name, ',');
  end;
  if Limits.BlockProcesses then
    Join(Result, ProcessFunctions, ',');
  if not Limits.AllowScriptOverrides and
     ((Limits.TimeoutSeconds > 0) or (Limits.MemoryLimitMB > 0)) then
    Join(Result, OverrideFunctions, ',');
end;

procedure AddLimitSettings(const Limits: TScriptLimits;
  const ScriptDirectory: string; Settings: TStrings);
var
  Paths, Disabled, Path: string;
begin
  if (Limits.TimeoutSeconds < 0) or (Limits.MemoryLimitMB < 0) then
    raise EPhpExtension.Create('Limits cannot be negative');
  if Limits.TimeoutSeconds > 0 then
    Settings.Add('max_execution_time=' + IntToStr(Limits.TimeoutSeconds));
  if Limits.MemoryLimitMB > 0 then
    Settings.Add('memory_limit=' + IntToStr(Limits.MemoryLimitMB) + 'M');
  if Length(Limits.OpenBaseDirs) > 0 then
  begin
    Paths := '';
    for Path in Limits.OpenBaseDirs do
      Join(Paths, Directory(Path), PathSep);
    Join(Paths, Directory(ScriptDirectory), PathSep);
    Settings.Add('open_basedir="' + Paths + '"');
  end;
  if Limits.BlockProcesses then
    Settings.Add('ffi.enable=0');
  Disabled := DisabledList(Limits);
  if Disabled <> '' then
    Settings.Add('disable_functions=' + Disabled);
end;

end.
