/// Turns a module definition into the entry PHP loads. One per process.
unit PhpExt.Zend.Binding;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.ModuleDefinition, PhpExt.Zend.Abi;

/// Definition must outlive PHP. Returns nil when the engine lacks a symbol.
function BindModule(Definition: TModuleDefinition): PZendModuleEntry;

implementation

uses
  PhpExt.Core.Registry, PhpExt.Core.ClassValidator,
  PhpExt.Core.ExtensionError, PhpExt.Zend.Api, PhpExt.Zend.NativeApi,
  PhpExt.Zend.InfoApi, PhpExt.Zend.Module, PhpExt.Zend.Dispatch,
  PhpExt.Zend.Guard, PhpExt.Zend.Callables, PhpExt.Zend.Resources,
  PhpExt.Zend.Config, PhpExt.Zend.Lifecycle, PhpExt.Zend.Hooks,
  PhpExt.Zend.ObjectFactory;

var
  GModule: TPhpModule = nil;

function BindModule(Definition: TModuleDefinition): PZendModuleEntry;
var
  Api: TZendApi;
  ClassApi: TZendClassApi;
  ConfigApi: TZendConfigApi;
  NativeApi: TZendNativeApi;
  InfoApi: TZendInfoApi;
  Functions: TFunctionRegistry;
begin
  Result := nil;
  if GModule <> nil then
    raise EPhpExtension.Create('A module is already bound');
  if not (LoadZendApi(Api) and LoadZendClassApi(ClassApi) and
    LoadZendConfigApi(ConfigApi) and LoadZendNativeApi(NativeApi) and
    LoadZendInfoApi(InfoApi)) then
    Exit;
  ValidateClasses(Definition.Classes);
  Functions := Definition.ReleaseFunctions;
  try
    GModule := TPhpModule.Create(Definition.Name, Definition.Version, Functions,
      PhpDispatch);
  except
    Functions.Free;
    raise;
  end;
  ConfigureDispatcher(Api, GModule.Registry);
  ConfigureGuard(NativeApi);
  ConfigureCallables(Api, NativeApi);
  ConfigureResources(NativeApi);
  ConfigureObjectFactory(Api, ClassApi);
  ConfigureMethods(ClassApi, Definition.Classes);
  AttachLifecycle(GModule.Entry, ConfigApi, Definition.Constants,
    Definition.Settings, ClassApi, Definition.Classes, PhpDispatch,
    Definition.Lifecycle);
  AttachHooks(GModule.Entry, InfoApi, Definition.Lifecycle, Definition.Info);
  Result := GModule.Entry;
end;

initialization

finalization
  GModule.Free;

end.
