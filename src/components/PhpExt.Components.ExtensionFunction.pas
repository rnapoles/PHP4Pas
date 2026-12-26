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
  PhpExt.Components.ArgumentBinder, PhpExt.Components.VariantValues;

constructor TExtensionFunction.Create(AOwner: TComponent; ATarget: TPHPFunction);
begin
  inherited Create(AOwner);
  FTarget := ATarget;
end;

function TExtensionFunction.Invoke(const Args: IArgumentList): TPhpValue;
var
  Returned: Variant;
begin
  BindArguments(FTarget.Parameters, Args);
  Returned := Null;
  FTarget.OnExecute(FTarget, FTarget.Parameters, Returned);
  Result := FromVariant(Returned);
end;

end.
