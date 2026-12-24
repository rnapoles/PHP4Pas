/// class PasDimensionException extends PasShapeException
unit Sample.DimensionException;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.ClassRegistry;

const
  InvalidDimensionCode = 1;

procedure DefineDimensionException(Classes: TClassRegistry);

implementation

procedure DefineDimensionException(Classes: TClassRegistry);
begin
  Classes.Add('PasDimensionException').Extends(Classes.Find('PasShapeException'));
end;

end.
