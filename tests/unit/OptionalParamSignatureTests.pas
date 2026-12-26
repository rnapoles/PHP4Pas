unit OptionalParamSignatureTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  TestKit, PhpExt.Core.Types, PhpExt.Core.Signature, PhpExt.Core.ExtensionError,
  PhpExt.Components.FunctionParams, PhpExt.Components.FunctionParam,
  PhpExt.Components.ParamSignature;

function Declare(Kind: TPhpType; const Default: string): TPhpParam;
var
  Params: TFunctionParams;
  Item: TFunctionParam;
begin
  Params := TFunctionParams.Create(nil);
  try
    Item := Params.Add;
    Item.Name := 'p';
    Item.ParamType := Kind;
    Item.Optional := True;
    Item.DefaultValue := Default;
    Result := ParamsSignature(Params)[0];
  finally
    Params.Free;
  end;
end;

procedure TypesTheDefault;
var
  P: TPhpParam;
begin
  P := Declare(ptInt, '5');
  Check(P.Optional and (P.Default.Kind = pvInt), 'not an optional int');
  CheckEquals(5, P.Default.Int);
end;

procedure BadInt;
begin
  Declare(ptInt, 'five');
end;

procedure ArrayText;
begin
  Declare(ptArray, '');
end;

procedure RejectsBadDefaults;
begin
  CheckRaises(BadInt, EPhpExtension);
  CheckRaises(ArrayText, EPhpExtension);
end;

initialization
  Test('optional parameter default has the declared type', TypesTheDefault);
  Test('optional parameter rejects a default that does not fit', RejectsBadDefaults);

end.
