/// Adapts a TPHPFunction of an extension to the core callback.
unit PhpExt.Components.ExtensionFunction;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Core.Types, PhpExt.Core.ArgumentList, PhpExt.Components.PhpFunction;

type
  TExtensionFunction = class(TComponent)
  private
    FTarget: TPHPFunction;
  public
    constructor Create(AOwner: TComponent; ATarget: TPHPFunction); reintroduce;
    function Invoke(const Args: IArgumentList): TPhpValue;
  end;

implementation

uses
  {$IFNDEF FPC}System.Variants{$ELSE}Variants{$ENDIF},
  PhpExt.Components.ArgumentBinder, PhpExt.Components.FunctionParams,
  PhpExt.Components.VariantValues;

constructor TExtensionFunction.Create(AOwner: TComponent; ATarget: TPHPFunction);
begin
  inherited Create(AOwner);
  FTarget := ATarget;
end;

function TExtensionFunction.Invoke(const Args: IArgumentList): TPhpValue;
var
  Returned: Variant;
  Params: TFunctionParams;
begin
  Params := CreateCallParams(FTarget.Parameters, Args);
  try
    Returned := Null;
    FTarget.OnExecute(FTarget, Params, Returned);
    Result := FromVariant(Returned);
  finally
    Params.Free;
  end;
end;

end.
