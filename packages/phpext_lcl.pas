{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit phpext_lcl;

{$warn 5023 off : no warning about unused units}
interface

uses
  PhpExt.Core.Registry, PhpExt.Embed.Contracts, PhpExt.Embed.TempFile, 
  PhpExt.Embed.Script, PhpExt.Components, PhpExt.Components.Register, 
  PhpExt.Core.Types, PhpExt.Core.Arrays, PhpExt.Core.Signature, 
  PhpExt.Process.Launcher, PhpExt.Process.Runtime, PhpExt.Engine.Api, 
  PhpExt.Engine.Bailout, PhpExt.Engine.Host, PhpExt.Engine.Base, 
  PhpExt.Engine.Script, PhpExt.Engine.Source, PhpExt.Engine.Eval, 
  PhpExt.Core.Constants, PhpExt.Core.IniRegistry, PhpExt.Core.Settings, 
  PhpExt.Core.Limits, PhpExt.Embed.Errors, PhpExt.Embed.Collector, 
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
