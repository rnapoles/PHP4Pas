unit ModuleSettingsBuildTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  TestKit, PhpExt.Core.Types, PhpExt.Core.Signature, PhpExt.Core.ExtensionError,
  PhpExt.Core.ModuleDefinition, PhpExt.Components.PHPExtension,
  PhpExt.Components.ExtensionBuilder;

procedure DeclaresSettingsAndConstants;
var
  E: TPHPExtension;
  M: TModuleDefinition;
begin
  E := TPHPExtension.Create(nil);
  M := nil;
  try
    E.ModuleName := 'm';
    E.Constants.Add.Name := 'M_NAME';
    with E.IniEntries.Add do
    begin
      Name := 'm.size';
      DefaultValue := '2K';
    end;
    M := BuildExtensionDefinition(E);
    CheckEquals(1, M.Constants.Count);
    CheckEquals(1, M.Settings.Count);
    CheckEquals(2048, E.IniInteger('m.size'));
  finally
    M.Free;
    E.Free;
  end;
end;

initialization
  Test('builder declares constants and ini entries', DeclaresSettingsAndConstants);

end.
