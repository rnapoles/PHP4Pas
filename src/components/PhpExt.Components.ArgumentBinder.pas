/// Moves the arguments of a call into the published parameters.
unit PhpExt.Components.ArgumentBinder;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.ArgumentList, PhpExt.Components.FunctionParams;

procedure BindArguments(Params: TFunctionParams; const Args: IArgumentList);

implementation

uses
  PhpExt.Components.VariantValues;

procedure BindArguments(Params: TFunctionParams; const Args: IArgumentList);
var
  I: Integer;
begin
  for I := 0 to Params.Count - 1 do
    Params[I].Value := ToVariant(Args.Value(I), Params[I].ParamType);
end;

end.
