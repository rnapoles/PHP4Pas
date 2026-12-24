/// class PasSquare extends PasRectangle
unit Sample.Square;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.ClassRegistry;

procedure DefineSquare(Classes: TClassRegistry);

implementation

uses
  PhpExt.Core.Types, PhpExt.Core.ArgumentList, PhpExt.Core.PhpObject,
  PhpExt.Core.Signature, PhpExt.Core.ClassDefinition, Sample.Rectangle;

function Construct(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
begin
  SetSides(Self, Args.AsFloat(0), Args.AsFloat(0));
  Result := TPhpValue.Null;
end;

procedure DefineSquare(Classes: TClassRegistry);
var
  Square: TClassDefinition;
begin
  Square := Classes.Add('PasSquare');
  Square.Extends(Classes.Find('PasRectangle'));
  Square.AddMethod('__construct', [Param('side', ptFloat)], ptNone, Construct);
end;

end.
