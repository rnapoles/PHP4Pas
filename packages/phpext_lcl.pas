{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit phpext_lcl;

{$warn 5023 off : no warning about unused units}
interface

uses
  PhpExt.Components.ControlMethods,
  PhpExt.Components.ObjectPrelude,
  PhpExt.Components.ObjectFunctions,
  PhpExt.Components.ObjectCall,
  PhpExt.Components.ObjectAccess,
  PhpExt.Components.ObjectMethods,
  PhpExt.Components.ObjectTable,
  PhpExt.Components.VariantValues,
  PhpExt.Embed.ScalarText,
  PhpExt.Components.Constant,
  PhpExt.Components.Constants,
  PhpExt.Components.EngineClient,
  PhpExt.Components.FunctionParam,
  PhpExt.Components.FunctionParams,
  PhpExt.Components.LibraryModule,
  PhpExt.Components.LibraryRef,
  PhpExt.Components.LibraryRefs,
  PhpExt.Components.Options,
  PhpExt.Components.ParamSignature,
  PhpExt.Components.ArgumentBinder,
  PhpExt.Components.DeclaredValue,
  PhpExt.Components.ClassProperty,
  PhpExt.Components.ClassProperties,
  PhpExt.Components.PHPClassInstance,
  PhpExt.Components.PHPClassMethod,
  PhpExt.Components.PHPClassMethods,
  PhpExt.Components.PHPExtension,
  PhpExt.Core.PhpObjectRef,
  PhpExt.Core.ObjectFactory,
  PhpExt.Components.DeclaredProperties,
  PhpExt.Components.PHPClass,
  PhpExt.Components.PHPIniEntry,
  PhpExt.Components.PHPIniEntries,
  PhpExt.Components.PHPPropertyValues,
  PhpExt.Components.PHPInterfaceMethod,
  PhpExt.Components.PHPInterfaceMethods,
  PhpExt.Components.PHPInterface,
  PhpExt.Components.TypedCallable, PhpExt.Components.DeclaredReturn, PhpExt.Core.TypeMismatch, PhpExt.Core.ArgumentCount, 
  PhpExt.Components.PhpFunction,
  PhpExt.Components.PhpFunctions,
  PhpExt.Components.PhpLibrary,
  PhpExt.Components.ScriptErrors,
  PhpExt.Components.Settings,
  PhpExt.Components.ValueItem,
  PhpExt.Components.ValueItems,
  PhpExt.Components.Variable,
  PhpExt.Components.VariableScanner,
  PhpExt.Components.Variables,
  PhpExt.Core.ArgumentError,
  PhpExt.Core.ArgumentList,
  PhpExt.Core.Arrays,
  PhpExt.Core.PhpCallable,
  PhpExt.Core.SafeMath,
  PhpExt.Embed.Context,
  PhpExt.Embed.ContextRuntime,
  PhpExt.Embed.ContextScript,
  PhpExt.Embed.Locate,
  PhpExt.Engine.Values,
  PhpExt.Zend.Abi,
  PhpExt.Zend.Api,
  PhpExt.Zend.Marshal,
  PhpExt.Components.Engine, PhpExt.Components.Register, 
  PhpExt.Components.Script, PhpExt.Core.ExtensionError, PhpExt.Core.Limits, 
  PhpExt.Core.PhpArray, PhpExt.Core.Signature, PhpExt.Core.Types, 
  PhpExt.Embed.Collector, PhpExt.Embed.Contracts, PhpExt.Embed.EmbedError, 
  PhpExt.Embed.Errors, PhpExt.Embed.HostModule, PhpExt.Embed.PhpRuntime, 
  PhpExt.Embed.Script, PhpExt.Embed.TempFile, PhpExt.Engine.Api, 
  PhpExt.Engine.Bailout, PhpExt.Engine.Base, PhpExt.Engine.Eval, 
  PhpExt.Engine.Host, PhpExt.Engine.PhpHost, PhpExt.Engine.Script, 
  PhpExt.Engine.Source, PhpExt.Process.Launcher, PhpExt.Process.Runtime, 
  PhpExt.Components.BackgroundRun,
  PhpExt.Thread.BackgroundRuntime,
  PhpExt.Thread.Call,
  PhpExt.Thread.Dedicated,
  PhpExt.Thread.FileCall,
  PhpExt.Thread.PhpThread,
  PhpExt.Thread.Runtime,
  PhpExt.Thread.Shared,
  PhpExt.Thread.Worker,
  PhpExt.Components.WebScript,
  PhpExt.Web.Prelude,
  PhpExt.Web.Report,
  PhpExt.Web.Request,
  PhpExt.Web.Response,
  PhpExt.Web.Runner,
  PhpExt.Web.SessionOptions,
  PhpExt.Web.Text,
  LazarusPackageIntf;

implementation

procedure Register;
begin
  RegisterUnit('PhpExt.Components.Register', 
    @PhpExt.Components.Register.Register);
end;

initialization
  RegisterPackage('phpext_lcl', @Register);
end.
