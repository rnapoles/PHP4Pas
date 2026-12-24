/// class PasShapeException extends RuntimeException
unit Sample.ShapeException;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.ClassRegistry;

procedure DefineShapeException(Classes: TClassRegistry);

implementation

uses
  PhpExt.Core.Members;

procedure DefineShapeException(Classes: TClassRegistry);
begin
  Classes.Add('PasShapeException').ExtendsBuiltIn(bpRuntimeException);
end;

end.
