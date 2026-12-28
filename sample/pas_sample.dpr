library pas_sample;

{$I ../src/PhpExt.inc}

{$IFDEF FPC}{$HINTS OFF}{$ENDIF} { units listed only for the IDE project are not hints worth showing }
uses
  {$IFDEF UNIX}{$IFDEF PHPZTS}cthreads,{$ENDIF}{$ENDIF}
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.ArgumentError in '../src/core/PhpExt.Core.ArgumentError.pas',
  PhpExt.Core.ArgumentList in '../src/core/PhpExt.Core.ArgumentList.pas',
  PhpExt.Core.Arguments in '../src/core/PhpExt.Core.Arguments.pas',
  PhpExt.Core.Arrays in '../src/core/PhpExt.Core.Arrays.pas',
  PhpExt.Core.BaseModuleLifecycle in '../src/core/PhpExt.Core.BaseModuleLifecycle.pas',
  PhpExt.Core.CallbackAborted in '../src/core/PhpExt.Core.CallbackAborted.pas',
  PhpExt.Core.Callbacks in '../src/core/PhpExt.Core.Callbacks.pas',
  PhpExt.Core.ClassDefinition in '../src/core/PhpExt.Core.ClassDefinition.pas',
  PhpExt.Core.ClassRegistry in '../src/core/PhpExt.Core.ClassRegistry.pas',
  PhpExt.Core.ClassValidator in '../src/core/PhpExt.Core.ClassValidator.pas',
  PhpExt.Core.Constants in '../src/core/PhpExt.Core.Constants.pas',
  PhpExt.Core.DynamicArray in '../src/core/PhpExt.Core.DynamicArray.pas',
  PhpExt.Core.ExtensionError in '../src/core/PhpExt.Core.ExtensionError.pas',
  PhpExt.Core.FunctionDefinition in '../src/core/PhpExt.Core.FunctionDefinition.pas',
  PhpExt.Core.InfoTable in '../src/core/PhpExt.Core.InfoTable.pas',
  PhpExt.Core.IniRegistry in '../src/core/PhpExt.Core.IniRegistry.pas',
  PhpExt.Core.Limits in '../src/core/PhpExt.Core.Limits.pas',
  PhpExt.Core.Members in '../src/core/PhpExt.Core.Members.pas',
  PhpExt.Core.MethodDefinition in '../src/core/PhpExt.Core.MethodDefinition.pas',
  PhpExt.Core.ModuleDefinition in '../src/core/PhpExt.Core.ModuleDefinition.pas',
  PhpExt.Core.ModuleInfo in '../src/core/PhpExt.Core.ModuleInfo.pas',
  PhpExt.Core.ModuleLifecycle in '../src/core/PhpExt.Core.ModuleLifecycle.pas',
  PhpExt.Core.PhpArray in '../src/core/PhpExt.Core.PhpArray.pas',
  PhpExt.Core.PhpCallable in '../src/core/PhpExt.Core.PhpCallable.pas',
  PhpExt.Core.PhpObject in '../src/core/PhpExt.Core.PhpObject.pas',
  PhpExt.Core.Properties in '../src/core/PhpExt.Core.Properties.pas',
  PhpExt.Core.Registry in '../src/core/PhpExt.Core.Registry.pas',
  PhpExt.Core.SafeMath in '../src/core/PhpExt.Core.SafeMath.pas',
  PhpExt.Core.Settings in '../src/core/PhpExt.Core.Settings.pas',
  PhpExt.Core.Signature in '../src/core/PhpExt.Core.Signature.pas',
  PhpExt.Core.ThrowError in '../src/core/PhpExt.Core.ThrowError.pas',
  PhpExt.Core.Types in '../src/core/PhpExt.Core.Types.pas',
  PhpExt.Zend.Abi in '../src/zend/PhpExt.Zend.Abi.pas',
  PhpExt.Zend.Api in '../src/zend/PhpExt.Zend.Api.pas',
  PhpExt.Zend.Binding in '../src/zend/PhpExt.Zend.Binding.pas',
  PhpExt.Zend.Callables in '../src/zend/PhpExt.Zend.Callables.pas',
  PhpExt.Zend.Classes in '../src/zend/PhpExt.Zend.Classes.pas',
  PhpExt.Zend.Config in '../src/zend/PhpExt.Zend.Config.pas',
  PhpExt.Zend.Dispatch in '../src/zend/PhpExt.Zend.Dispatch.pas',
  PhpExt.Zend.FunctionTable in '../src/zend/PhpExt.Zend.FunctionTable.pas',
  PhpExt.Zend.Guard in '../src/zend/PhpExt.Zend.Guard.pas',
  PhpExt.Zend.Hooks in '../src/zend/PhpExt.Zend.Hooks.pas',
  PhpExt.Zend.InfoApi in '../src/zend/PhpExt.Zend.InfoApi.pas',
  PhpExt.Zend.InfoWriter in '../src/zend/PhpExt.Zend.InfoWriter.pas',
  PhpExt.Zend.Lifecycle in '../src/zend/PhpExt.Zend.Lifecycle.pas',
  PhpExt.Zend.Marshal in '../src/zend/PhpExt.Zend.Marshal.pas',
  PhpExt.Zend.Module in '../src/zend/PhpExt.Zend.Module.pas',
  PhpExt.Zend.NativeApi in '../src/zend/PhpExt.Zend.NativeApi.pas',
  PhpExt.Zend.Objects in '../src/zend/PhpExt.Zend.Objects.pas',
  PhpExt.Zend.Resources in '../src/zend/PhpExt.Zend.Resources.pas',
  PhpExt.Zend.StaticProperties in '../src/zend/PhpExt.Zend.StaticProperties.pas',
  PhpExt.Zend.ZvalHolder in '../src/zend/PhpExt.Zend.ZvalHolder.pas',
  PhpExt.Zend.ZvalReader in '../src/zend/PhpExt.Zend.ZvalReader.pas',
  Sample.Add in 'Sample.Add.pas',
  Sample.Average in 'Sample.Average.pas',
  Sample.Configuration in 'Sample.Configuration.pas',
  Sample.Counter in 'Sample.Counter.pas',
  Sample.Describe in 'Sample.Describe.pas',
  Sample.DimensionException in 'Sample.DimensionException.pas',
  Sample.Events in 'Sample.Events.pas',
  Sample.Fibonacci in 'Sample.Fibonacci.pas',
  Sample.FileClass in 'Sample.FileClass.pas',
  Sample.Greet in 'Sample.Greet.pas',
  Sample.Info in 'Sample.Info.pas',
  Sample.Lifecycle in 'Sample.Lifecycle.pas',
  Sample.LineFile in 'Sample.LineFile.pas',
  Sample.Map in 'Sample.Map.pas',
  Sample.Rectangle in 'Sample.Rectangle.pas',
  Sample.Registration in 'Sample.Registration.pas',
  Sample.Reverse in 'Sample.Reverse.pas',
  Sample.ShapeException in 'Sample.ShapeException.pas',
  Sample.ShapeInterface in 'Sample.ShapeInterface.pas',
  Sample.SocketClass in 'Sample.SocketClass.pas',
  Sample.Square in 'Sample.Square.pas',
  Sample.Sum in 'Sample.Sum.pas',
  Sample.Swap in 'Sample.Swap.pas';

var
  GDefinition: TModuleDefinition = nil;
  GEntry: PZendModuleEntry = nil;
  { PHP dereferences the result of get_module without a nil check. An entry with
    API number 0 makes it report an incompatible module instead of crashing. }
  GRejected: TZendModuleEntry;

function get_module: PZendModuleEntry; cdecl;
begin
  FillChar(GRejected, SizeOf(GRejected), 0);
  GRejected.Size := SizeOf(GRejected);
  GRejected.Name := 'pas_sample';
  Result := @GRejected;
  try
    if GEntry = nil then
    begin
      GDefinition := TModuleDefinition.Create('pas_sample', '1.0.0');
      RegisterSampleModule(GDefinition);
      GEntry := BindModule(GDefinition);
    end;
    if GEntry <> nil then
      Result := GEntry;
  except
    Result := @GRejected;
  end;
end;

exports
  get_module;

begin
end.
