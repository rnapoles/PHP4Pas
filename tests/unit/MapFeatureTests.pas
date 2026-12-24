unit MapFeatureTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, TestArguments, PhpExt.Core.Types, Sample.Map;

type
  TDouble = class(TInterfacedObject, IPhpCallable)
    function Call(const Values: array of TPhpValue): TPhpValue;
  end;

function TDouble.Call(const Values: array of TPhpValue): TPhpValue;
begin
  Result := TPhpValue.FromInt(Values[0].Int * 2);
end;

procedure MapsItems;
var R: TPhpValue;
begin
  R := PasMap(Args([IntList([1, 2]), TPhpValue.FromCallable(TDouble.Create)]));
  CheckEquals(4, R.Arr.Value(1).Int);
end;

initialization
  Test('pas_map applies the callback to each item', MapsItems);

end.
