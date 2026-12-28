unit MapFeatureTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, TestArguments, PhpExt.Core.Types, Sample.Map,
  PhpExt.Core.PhpCallable, PhpExt.Core.PhpArray;

{$IFDEF FPC}{$HINTS OFF}{$ENDIF} { FPC 3.2 misreads const open arrays }
type
  TDouble = class(TInterfacedObject, IPhpCallable)
    function Call(const Values: array of TPhpValue): TPhpValue;
  end;

function TDouble.Call(const Values: array of TPhpValue): TPhpValue;
begin
  Result := TPhpValue.FromInt(Values[0].Int * 2);
end;
{$IFDEF FPC}{$HINTS ON}{$ENDIF}

procedure MapsItems;
var R: TPhpValue;
begin
  R := PasMap(Args([IntList([1, 2]), CallableValue(TDouble.Create)]));
  CheckEquals(4, ArrayOf(R).Value(1).Int);
end;

initialization
  Test('pas_map applies the callback to each item', MapsItems);

end.
