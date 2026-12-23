{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit phpext_lcl;

{$warn 5023 off : no warning about unused units}
interface

uses
  PhpExt.Core.Registry, PhpExt.Embed.Contracts, PhpExt.Embed.TempFile, 
  PhpExt.Embed.Loader, PhpExt.Embed.Script, PhpExt.Embed.Runtime, 
  PhpExt.Components, PhpExt.Components.Register, PhpExt.Core.Types, 
  PhpExt.Core.Arrays, PhpExt.Core.Signature, PhpExt.Process.Launcher, 
  PhpExt.Process.Runtime, LazarusPackageIntf;

implementation

procedure Register;
begin
  RegisterUnit('PhpExt.Components.Register', 
    @PhpExt.Components.Register.Register);
end;

initialization
  RegisterPackage('phpext_lcl', @Register);
end.
