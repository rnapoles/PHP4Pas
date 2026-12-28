unit CollectionParamTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  {$IFNDEF FPC}System.Variants{$ELSE}Variants{$ENDIF},
  TestKit, TestArguments, PhpExt.Core.Types, PhpExt.Core.Signature,
  PhpExt.Core.PhpArray, PhpExt.Core.Arrays, PhpExt.Core.PhpCallable,
  PhpExt.Core.ExtensionError, PhpExt.Components.FunctionParams,
  PhpExt.Components.FunctionParam, PhpExt.Components.ArgumentBinder;

{$IFDEF FPC}{$HINTS OFF}{$ENDIF} { FPC 3.2 misreads const open arrays }
type
  TSum = class(TInterfacedObject, IPhpCallable)
    function Call(const Args: array of TPhpValue): TPhpValue;
  end;

function TSum.Call(const Args: array of TPhpValue): TPhpValue;
begin
  Result := TPhpValue.FromInt(Args[0].Int + Args[1].Int);
end;
{$IFDEF FPC}{$HINTS ON}{$ENDIF}

function Bound(Kind: TPhpType; const Argument: TPhpValue): TFunctionParams;
var
  Declared: TFunctionParams;
begin
  Declared := TFunctionParams.Create(nil);
  try
    Declared.Add.ParamType := Kind;
    Result := CreateCallParams(Declared, Args([Argument]));
  finally
    Declared.Free;
  end;
end;

procedure ExposesTheArray;
var
  Items: IPhpArray;
  Params: TFunctionParams;
begin
  Items := NewPhpArray;
  Items.Append(TPhpValue.FromInt(3));
  Params := Bound(ptArray, ArrayValue(Items));
  try
    CheckEquals(3, Params[0].AsArray.Value(0).Int);
  finally
    Params.Free;
  end;
end;

procedure CallsTheCallable;
var
  Params: TFunctionParams;
  Total: Int64;
begin
  Params := Bound(ptCallable, CallableValue(TSum.Create));
  try
    Total := Params[0].Call([2, 3]);
    CheckEquals(5, Total);
  finally
    Params.Free;
  end;
end;

procedure CallWithoutCallable;
var
  Params: TFunctionParams;
begin
  Params := Bound(ptCallable, TPhpValue.Null);
  try
    Params[0].Call([]);
  finally
    Params.Free;
  end;
end;

procedure RejectsAMissingCallable;
begin
  CheckRaises(CallWithoutCallable, EPhpExtension);
end;

initialization
  Test('an array parameter exposes the PHP array', ExposesTheArray);
  Test('a callable parameter can be called with variants', CallsTheCallable);
  Test('calling a missing callable raises', RejectsAMissingCallable);

end.
