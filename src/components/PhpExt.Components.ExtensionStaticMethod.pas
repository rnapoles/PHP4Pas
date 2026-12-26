/// Adapts a static TPHPClassMethod to the core callback.
unit PhpExt.Components.ExtensionStaticMethod;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Core.Types, PhpExt.Core.ArgumentList, PhpExt.Core.Properties,
  PhpExt.Components.PHPPropertyValues, PhpExt.Components.PHPClassMethod;

type
  TExtensionStaticMethod = class(TComponent)
  private
    FTarget: TPHPClassMethod;
    FDeclared: TClassPropertyArray;
  public
    constructor Create(AOwner: TComponent; ATarget: TPHPClassMethod;
      const ADeclared: TClassPropertyArray); reintroduce;
    function Invoke(const Statics: IPhpProperties;
      const Args: IArgumentList): TPhpValue;
  end;

implementation

uses
  {$IFNDEF FPC}System.Variants{$ELSE}Variants{$ENDIF},
  PhpExt.Components.ArgumentBinder, PhpExt.Components.FunctionParams,
  PhpExt.Components.VariantValues;

constructor TExtensionStaticMethod.Create(AOwner: TComponent;
  ATarget: TPHPClassMethod; const ADeclared: TClassPropertyArray);
begin
  inherited Create(AOwner);
  FTarget := ATarget;
  FDeclared := ADeclared;
end;

function TExtensionStaticMethod.Invoke(const Statics: IPhpProperties;
  const Args: IArgumentList): TPhpValue;
var
  Values: TPHPPropertyValues;
  Returned: Variant;
  Params: TFunctionParams;
begin
  Values := TPHPPropertyValues.Create(Statics, FDeclared);
  try
    Params := CreateCallParams(FTarget.Parameters, Args);
    try
      Returned := Null;
      FTarget.OnExecuteStatic(FTarget, Values, Params, Returned);
      Result := FromVariant(Returned);
    finally
      Params.Free;
    end;
  finally
    Values.Free;
  end;
end;

end.
