unit StrictTypesTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  TestKit, PhpExt.Core.Signature, PhpExt.Core.ExtensionError,
  PhpExt.Components.FunctionParams, PhpExt.Components.FunctionParam,
  PhpExt.Components.PhpFunction, PhpExt.Components.ParamSignature,
  PhpExt.Components.DeclaredReturn;

function Signature(Kind: TPhpType; Nullable, Strict: Boolean): TPhpParam;
var
  Params: TFunctionParams;
  Item: TFunctionParam;
begin
  Params := TFunctionParams.Create(nil);
  try
    Item := Params.Add;
    Item.Name := 'a';
    Item.ParamType := Kind;
    Item.Nullable := Nullable;
    Result := ParamsSignature(Params, Strict)[0];
  finally
    Params.Free;
  end;
end;

procedure StaysUntypedByDefault;
begin
  Check(Signature(ptInt, True, False).Kind = ptMixed, 'must be untyped');
end;

procedure DeclaresTypeAndNull;
var
  Item: TPhpParam;
begin
  Item := Signature(ptInt, True, True);
  Check((Item.Kind = ptInt) and Item.Nullable, 'must be ?int');
end;

procedure BuildArray;
begin
  Signature(ptArray, False, True);
end;

procedure RejectsArray;
begin
  CheckRaises(BuildArray, EPhpExtension);
end;

procedure IgnoresReturnTypeUnlessStrict;
var
  List: TCollection;
  Item: TPHPFunction;
begin
  List := TCollection.Create(TPHPFunction);
  try
    Item := TPHPFunction(List.Add);
    Item.ReturnType := ptInt;
    Check(DeclaredReturn(Item) = ptMixed, 'untyped');
    Item.StrictTypes := True;
    Check(DeclaredReturn(Item) = ptInt, 'typed');
  finally
    List.Free;
  end;
end;

initialization
  Test('parameters stay untyped by default', StaysUntypedByDefault);
  Test('strict parameter declares type and null', DeclaresTypeAndNull);
  Test('strict parameter rejects array', RejectsArray);
  Test('return type applies only when strict', IgnoresReturnTypeUnlessStrict);

end.
