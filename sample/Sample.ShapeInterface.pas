/// interface PasShape { const UNIT; area(): float }
unit Sample.ShapeInterface;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.ClassRegistry;

procedure DefineShapeInterface(Classes: TClassRegistry);

implementation

uses
  PhpExt.Core.Types, PhpExt.Core.Signature, PhpExt.Core.ClassDefinition;

procedure DefineShapeInterface(Classes: TClassRegistry);
var
  Shape: TClassDefinition;
begin
  Shape := Classes.AddInterface('PasShape');
  Shape.AddConstant('UNIT', TPhpValue.FromString('cm'));
  Shape.AddAbstractMethod('area', [], ptFloat);
end;

end.
