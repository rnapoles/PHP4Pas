library pas_sample;

{$I ../src/PhpExt.inc}

uses
  {$IFDEF UNIX}{$IFDEF PHPZTS}cthreads,{$ENDIF}{$ENDIF}
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.SafeMath in '../src/core/PhpExt.Core.SafeMath.pas',
  PhpExt.Core.DynamicArray in '../src/core/PhpExt.Core.DynamicArray.pas',
  PhpExt.Core.Types in '../src/core/PhpExt.Core.Types.pas',
  PhpExt.Core.Arrays in '../src/core/PhpExt.Core.Arrays.pas',
  PhpExt.Core.Signature in '../src/core/PhpExt.Core.Signature.pas',
  PhpExt.Core.Arguments in '../src/core/PhpExt.Core.Arguments.pas',
  PhpExt.Core.Constants in '../src/core/PhpExt.Core.Constants.pas',
  PhpExt.Core.IniRegistry in '../src/core/PhpExt.Core.IniRegistry.pas',
  PhpExt.Core.Settings in '../src/core/PhpExt.Core.Settings.pas',
  PhpExt.Core.Registry in '../src/core/PhpExt.Core.Registry.pas',
  PhpExt.Core.Classes in '../src/core/PhpExt.Core.Classes.pas',
  PhpExt.Zend.NativeApi in '../src/zend/PhpExt.Zend.NativeApi.pas',
  PhpExt.Zend.Guard in '../src/zend/PhpExt.Zend.Guard.pas',
  PhpExt.Zend.Callables in '../src/zend/PhpExt.Zend.Callables.pas',
  PhpExt.Zend.Resources in '../src/zend/PhpExt.Zend.Resources.pas',
  PhpExt.Zend.Config in '../src/zend/PhpExt.Zend.Config.pas',
  PhpExt.Zend.Lifecycle in '../src/zend/PhpExt.Zend.Lifecycle.pas',
  PhpExt.Zend.Objects in '../src/zend/PhpExt.Zend.Objects.pas',
  PhpExt.Zend.Classes in '../src/zend/PhpExt.Zend.Classes.pas',
  Sample.Counter in 'Sample.Counter.pas',
  PhpExt.Zend.Abi in '../src/zend/PhpExt.Zend.Abi.pas',
  PhpExt.Zend.Api in '../src/zend/PhpExt.Zend.Api.pas',
  PhpExt.Zend.Marshal in '../src/zend/PhpExt.Zend.Marshal.pas',
  PhpExt.Zend.Dispatch in '../src/zend/PhpExt.Zend.Dispatch.pas',
  PhpExt.Zend.Module in '../src/zend/PhpExt.Zend.Module.pas',
  Sample.Add in 'Sample.Add.pas',
  Sample.Reverse in 'Sample.Reverse.pas',
  Sample.Greet in 'Sample.Greet.pas',
  Sample.Sum in 'Sample.Sum.pas',
  Sample.Fibonacci in 'Sample.Fibonacci.pas',
  Sample.Average in 'Sample.Average.pas',
  Sample.Describe in 'Sample.Describe.pas',
  Sample.Swap in 'Sample.Swap.pas',
  Sample.Configuration in 'Sample.Configuration.pas',
  Sample.LineFile in 'Sample.LineFile.pas',
  Sample.FileClass in 'Sample.FileClass.pas',
  Sample.SocketClass in 'Sample.SocketClass.pas',
  Sample.Events in 'Sample.Events.pas',
  Sample.Map in 'Sample.Map.pas',
  Sample.Registration in 'Sample.Registration.pas';

var
  GModule: TPhpModule = nil;
  GClasses: TClassRegistry = nil;
  GConstants: TConstantRegistry = nil;
  GSettings: TIniRegistry = nil;
  { PHP dereferences the result of get_module without a nil check. An entry with
    API number 0 makes it report an incompatible module instead of crashing. }
  GRejected: TZendModuleEntry;

function get_module: PZendModuleEntry; cdecl;
var
  Api: TZendApi;
  ClassApi: TZendClassApi;
  ConfigApi: TZendConfigApi;
  NativeApi: TZendNativeApi;
  Registry: TFunctionRegistry;
begin
  FillChar(GRejected, SizeOf(GRejected), 0);
  GRejected.Size := SizeOf(GRejected);
  GRejected.Name := 'pas_sample';
  Result := @GRejected;
  try
    if GModule = nil then
    begin
      if not (LoadZendApi(Api) and LoadZendClassApi(ClassApi) and
        LoadZendConfigApi(ConfigApi) and LoadZendNativeApi(NativeApi)) then
        Exit;
      Registry := TFunctionRegistry.Create;
      try
        RegisterSampleFunctions(Registry);
        GModule := TPhpModule.Create('pas_sample', '1.0.0', Registry, PhpDispatch);
      except
        Registry.Free;
        raise;
      end;
      ConfigureDispatcher(Api, GModule.Registry);
      ConfigureGuard(NativeApi);
      ConfigureCallables(Api, NativeApi);
      ConfigureResources(NativeApi);
      GClasses := TClassRegistry.Create;
      RegisterSampleClasses(GClasses);
      ConfigureMethods(ClassApi, GClasses);
      GConstants := TConstantRegistry.Create;
      DefineSampleConstants(GConstants);
      GSettings := TIniRegistry.Create('pas_sample');
      DefineSampleSettings(GSettings);
      UseSettings(CreateSettingsReader(ConfigApi));
      AttachLifecycle(GModule.Entry, ConfigApi, GConstants, GSettings,
        ClassApi, GClasses, PhpDispatch);
    end;
    Result := GModule.Entry;
  except
    Result := @GRejected;
  end;
end;

exports
  get_module;

begin
end.
