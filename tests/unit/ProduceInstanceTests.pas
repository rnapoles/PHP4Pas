unit ProduceInstanceTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Core.Types, PhpExt.Core.ExtensionError, PhpExt.Core.PhpObject,
  PhpExt.Core.PhpObjectRef, PhpExt.Components.PHPClass,
  PhpExt.Components.VariantValues;

type
  TFakeRef = class(TInterfacedObject, IPhpObjectRef)
    function Properties: IPhpObject;
  end;

function TFakeRef.Properties: IPhpObject;
begin
  Result := nil;
end;

procedure ProduceUnbound;
var
  Target: TPHPClass;
begin
  Target := TPHPClass.Create(nil);
  try
    Target.ProduceInstance.Free;
  finally
    Target.Free;
  end;
end;

procedure RejectsClassOutsideAModule;
begin
  CheckRaises(ProduceUnbound, EPhpExtension);
end;

procedure ConvertsObjectReference;
var
  Held: Variant;
  Reference: IPhpObjectRef;
begin
  Reference := TFakeRef.Create;
  Held := IUnknown(Reference);
  Check(FromVariant(Held).Kind = pvObject, 'expected an object value');
end;

initialization
  Test('ProduceInstance needs a class that belongs to a module', RejectsClassOutsideAModule);
  Test('a produced object survives the trip through a Variant', ConvertsObjectReference);

end.
