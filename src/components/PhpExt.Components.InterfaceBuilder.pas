/// Adds a TPHPInterface to a module definition.
unit PhpExt.Components.InterfaceBuilder;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.ModuleDefinition, PhpExt.Components.PHPInterface;

/// Base interfaces must already be in the definition.
procedure BuildInterface(Source: TPHPInterface; Definition: TModuleDefinition);

implementation

uses
  PhpExt.Core.Signature, PhpExt.Core.ClassDefinition,
  PhpExt.Components.DeclaredReturn, PhpExt.Components.ParamSignature;

procedure BuildInterface(Source: TPHPInterface; Definition: TModuleDefinition);
var
  I: Integer;
  Target: TClassDefinition;
begin
  Target := Definition.Classes.AddInterface(UTF8Encode(Source.PHPInterfaceName));
  for I := 0 to Source.ExtendsInterfaces.Count - 1 do
    Target.AddInterface(
      Definition.Classes.Find(UTF8Encode(Source.ExtendsInterfaces[I])));
  for I := 0 to Source.Constants.Count - 1 do
    Target.AddConstant(UTF8Encode(Source.Constants[I].Name),
      Source.Constants[I].ConstantValue);
  for I := 0 to Source.Methods.Count - 1 do
    Target.AddAbstractMethod(UTF8Encode(Source.Methods[I].Name),
      ParamsSignature(Source.Methods[I].Parameters, Source.Methods[I].StrictTypes),
      DeclaredReturn(Source.Methods[I]), DeclaredReturnNullable(Source.Methods[I]));
end;

end.
