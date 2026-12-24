{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit phpext_lcl;

{$warn 5023 off : no warning about unused units}
interface

uses
  PhpExt.Components.Libraries,
  PhpExt.Components.Options,
  PhpExt.Components.Values,
  PhpExt.Embed.Context,
  PhpExt.Embed.Locate,
  PhpExt.Engine.Values,
  PhpExt.Core.ArgumentList,
  PhpExt.Core.Callbacks,
  PhpExt.Core.PhpCallable,
  PhpExt.Core.PhpObject,
  PhpExt.Core.Properties,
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
