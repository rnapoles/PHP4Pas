/// get_module for a library built from a TPHPExtension. Extensions only.
unit PhpExt.Components.ExtensionEntry;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Zend.Abi, PhpExt.Components.PHPExtension;

type
  TPHPExtensionFactory = function: TPHPExtension;

/// Creates the extension once; it then lives as long as the process.
/// Errors make PHP report an incompatible module instead of crashing.
function GetExtensionModule(Factory: TPHPExtensionFactory;
  const ModuleName: PAnsiChar): PZendModuleEntry;

implementation

uses
  PhpExt.Core.ModuleDefinition, PhpExt.Zend.Binding, PhpExt.Zend.Api, PhpExt.Zend.Config,
  PhpExt.Components.ExtensionBuilder;

var
  GEntry: PZendModuleEntry = nil;
  GExtension: TPHPExtension = nil;
  GDefinition: TModuleDefinition = nil;
  GRejected: TZendModuleEntry; { API number 0: PHP refuses to load it }

procedure ProvideSettings;
var
  Api: TZendConfigApi;
begin
  if LoadZendConfigApi(Api) then
    GExtension.UseSettings(CreateSettingsReader(Api));
end;

function GetExtensionModule(Factory: TPHPExtensionFactory;
  const ModuleName: PAnsiChar): PZendModuleEntry;
begin
  FillChar(GRejected, SizeOf(GRejected), 0);
  GRejected.Size := SizeOf(GRejected);
  GRejected.Name := ModuleName;
  Result := @GRejected;
  try
    if GEntry = nil then
    begin
      GExtension := Factory();
      GDefinition := BuildExtensionDefinition(GExtension);
      GEntry := BindModule(GDefinition);
      ProvideSettings;
    end;
    if GEntry <> nil then
      Result := GEntry;
  except
    Result := @GRejected; { nothing may unwind into PHP }
  end;
end;

end.
