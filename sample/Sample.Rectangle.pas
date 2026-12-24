/// class PasRectangle implements PasShape
unit Sample.Rectangle;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types, PhpExt.Core.ArgumentList, PhpExt.Core.PhpObject,
  PhpExt.Core.Properties, PhpExt.Core.ClassRegistry;

procedure DefineRectangle(Classes: TClassRegistry);
/// Throws PasDimensionException unless both sides are positive.
procedure SetSides(const Self: IPhpObject; Width, Height: Double);

implementation

uses
  PhpExt.Core.Signature, PhpExt.Core.Members, PhpExt.Core.ClassDefinition,
  PhpExt.Core.ThrowError, Sample.DimensionException;

const
  CreatedProperty = 'created';

procedure SetSides(const Self: IPhpObject; Width, Height: Double);
begin
  if not ((Width > 0) and (Height > 0)) then { also rejects NaN }
    raise EPhpThrow.Create('PasDimensionException', 'Sides must be positive',
      InvalidDimensionCode);
  Self.SetFloat('width', Width);
  Self.SetFloat('height', Height);
end;

function Construct(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
begin
  SetSides(Self, Args.AsFloat(0), Args.AsFloat(1));
  Result := TPhpValue.Null;
end;

function Area(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
begin
  Result := TPhpValue.FromFloat(Self.GetFloat('width') * Self.GetFloat('height'));
end;

{ a private static counter shared by every instance }
function CountCreated(const Statics: IPhpProperties;
  const Args: IArgumentList): TPhpValue;
var
  Count: Int64;
begin
  Count := Statics.GetInt(CreatedProperty);
  if Count < High(Int64) then
    Inc(Count);
  Statics.SetInt(CreatedProperty, Count);
  Result := TPhpValue.FromInt(Count);
end;

procedure DefineRectangle(Classes: TClassRegistry);
var
  Rectangle: TClassDefinition;
begin
  Rectangle := Classes.Add('PasRectangle');
  Rectangle.AddInterface(Classes.Find('PasShape'));
  Rectangle.AddConstant('SIDES', TPhpValue.FromInt(4));
  Rectangle.AddTypedProperty('width', ptFloat, TPhpValue.FromFloat(1));
  Rectangle.AddTypedProperty('height', ptFloat, TPhpValue.FromFloat(1));
  Rectangle.AddTypedProperty('label', ptString, TPhpValue.Null, viPublic, True);
  Rectangle.AddTypedProperty(CreatedProperty, ptInt, TPhpValue.FromInt(0),
    viPrivate, False, True);
  Rectangle.AddMethod('__construct',
    [Param('width', ptFloat), Param('height', ptFloat)], ptNone, Construct);
  Rectangle.AddMethod('area', [], ptFloat, Area);
  Rectangle.AddStaticMethod('register', [], ptInt, CountCreated);
end;

end.
