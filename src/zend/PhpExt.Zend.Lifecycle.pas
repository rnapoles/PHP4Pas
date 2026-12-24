/// Module startup and shutdown: constants, settings and classes.
unit PhpExt.Zend.Lifecycle;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.ModuleLifecycle, PhpExt.Core.Constants, PhpExt.Core.IniRegistry, PhpExt.Core.ClassRegistry,
  PhpExt.Zend.Abi, PhpExt.Zend.Api;

/// The registries must outlive the module.
procedure AttachLifecycle(Entry: PZendModuleEntry; const ConfigApi: TZendConfigApi;
  Constants: TConstantRegistry; Settings: TIniRegistry;
  const ClassApi: TZendClassApi; Classes: TClassRegistry; Handler: TZifHandler;
  const Hooks: IModuleLifecycle = nil);

implementation

uses
  PhpExt.Zend.Config, PhpExt.Zend.Classes, PhpExt.Zend.Resources;

var
  GConfigApi: TZendConfigApi;
  GClassApi: TZendClassApi;
  GConstants: TConstantRegistry;
  GSettings: TIniRegistry;
  GClasses: TClassRegistry;
  GHandler: TZifHandler;
  GIniTable: TZendIniTable;
  GHooks: IModuleLifecycle;

function ModuleStartup(Kind, ModuleNumber: Integer): Integer; cdecl;
begin
  Result := ZendSuccess;
  try
    GIniTable := BuildIniTable(GSettings);
    if Assigned(GConfigApi.RegisterIni) then
      GConfigApi.RegisterIni(@GIniTable[0], ModuleNumber, Kind)
    else
      GConfigApi.RegisterIniLegacy(@GIniTable[0], ModuleNumber);
    RegisterConstants(GConfigApi, GConstants, ModuleNumber);
    RegisterResourceType(ModuleNumber);
    RegisterClasses(GClassApi, GClasses, GHandler);
    if GHooks <> nil then
      GHooks.ModuleStartup;
  except
    Result := -1;
  end;
end;

function ModuleShutdown(Kind, ModuleNumber: Integer): Integer; cdecl;
begin
  Result := ZendSuccess;
  try
    if GHooks <> nil then
      GHooks.ModuleShutdown;
  except
    Result := -1;
  end;
  if Assigned(GConfigApi.UnregisterIni) then
    GConfigApi.UnregisterIni(ModuleNumber, Kind)
  else
    GConfigApi.UnregisterIniLegacy(ModuleNumber);
end;

procedure AttachLifecycle(Entry: PZendModuleEntry; const ConfigApi: TZendConfigApi;
  Constants: TConstantRegistry; Settings: TIniRegistry;
  const ClassApi: TZendClassApi; Classes: TClassRegistry; Handler: TZifHandler;
  const Hooks: IModuleLifecycle);
begin
  GHooks := Hooks;
  GConfigApi := ConfigApi;
  GConstants := Constants;
  GSettings := Settings;
  GClassApi := ClassApi;
  GClasses := Classes;
  GHandler := Handler;
  Entry.ModuleStartup := @ModuleStartup;
  Entry.ModuleShutdown := @ModuleShutdown;
end;

end.
