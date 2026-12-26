/// Gives every call its own copy of the published parameters, so recursive and
/// concurrent calls cannot overwrite each other's values.
unit PhpExt.Components.ArgumentBinder;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.ArgumentList, PhpExt.Components.FunctionParams;

/// Declared is only read. The caller frees the result.
function CreateCallParams(Declared: TFunctionParams;
  const Args: IArgumentList): TFunctionParams;

implementation

uses
  PhpExt.Components.VariantValues;

function CreateCallParams(Declared: TFunctionParams;
  const Args: IArgumentList): TFunctionParams;
var
  I: Integer;
begin
  Result := Declared.Clone;
  try
    for I := 0 to Result.Count - 1 do
    begin
      Result[I].Value := ToVariant(Args.Value(I), Result[I].ParamType);
      Result[I].Supplied := Args.Supplied(I);
    end;
  except
    Result.Free;
    raise;
  end;
end;

end.
