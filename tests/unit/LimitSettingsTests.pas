unit LimitSettingsTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  TestKit, PhpExt.Core.Types, PhpExt.Core.Limits,
  PhpExt.Core.ExtensionError;

function Build(const Limits: TScriptLimits): string;
var S: TStrings;
begin
  S := TStringList.Create;
  try
    AddLimitSettings(Limits, 'tmp', S);
    Result := S.Text;
  finally
    S.Free;
  end;
end;

procedure LocksOverrides;
var L: TScriptLimits;
begin
  L := TScriptLimits.None;
  L.TimeoutSeconds := 5;
  Check(Pos('disable_functions=set_time_limit,ini_set', Build(L)) > 0, 'not locked');
end;

procedure InjectedDirectory;
var L: TScriptLimits;
begin
  L := TScriptLimits.None;
  SetLength(L.OpenBaseDirs, 1);
  L.OpenBaseDirs[0] := 'a"'#10'disable_functions=';
  Build(L);
end;

procedure RejectsInjection;
begin
  CheckRaises(InjectedDirectory, EPhpExtension);
end;

procedure NothingByDefault;
begin
  Check(Build(TScriptLimits.None) = '', 'unexpected settings');
end;

initialization
  Test('a timeout locks ini_set and set_time_limit', LocksOverrides);
  Test('a directory cannot inject settings', RejectsInjection);
  Test('no limits add no settings', NothingByDefault);

end.
