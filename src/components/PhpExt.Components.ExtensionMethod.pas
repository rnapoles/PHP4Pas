/// Adapts a TPHPClassMethod to the core method callback.
unit PhpExt.Components.ExtensionMethod;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Core.Types, PhpExt.Core.ArgumentList, PhpExt.Core.PhpObject,
  PhpExt.Components.PHPPropertyValues, PhpExt.Components.PHPClassMethod;

type
  TExtensionMethod = class(TComponent)
  private
    FTarget: TPHPClassMethod;
    FDeclared: TClassPropertyArray;
    FNativeObject: Boolean;
  public
    constructor Create(AOwner: TComponent; ATarget: TPHPClassMethod;
      const ADeclared: TClassPropertyArray; ANativeObject: Boolean = False); reintroduce;
    function Invoke(const Target: IPhpObject; const Args: IArgumentList): TPhpValue;
  end;

implementation

uses
  {$IFNDEF FPC}System.Variants{$ELSE}Variants{$ENDIF},
  PhpExt.Components.ArgumentBinder, PhpExt.Components.FunctionParams,
  PhpExt.Components.VariantValues,
  PhpExt.Components.PHPClassInstance;

constructor TExtensionMethod.Create(AOwner: TComponent; ATarget: TPHPClassMethod;
  const ADeclared: TClassPropertyArray; ANativeObject: Boolean);
begin
  inherited Create(AOwner);
  FTarget := ATarget;
  FDeclared := ADeclared;
  FNativeObject := ANativeObject;
end;

function TExtensionMethod.Invoke(const Target: IPhpObject;
  const Args: IArgumentList): TPhpValue;
var
  Instance: TPHPClassInstance;
  Returned: Variant;
  Params: TFunctionParams;
begin
  Instance := TPHPClassInstance.Create(Target, FDeclared, FNativeObject);
  try
    Params := CreateCallParams(FTarget.Parameters, Args);
    try
      Returned := Null;
      FTarget.OnExecute(FTarget, Instance, Params, Returned);
      Result := FromVariant(Returned);
    finally
      Params.Free;
    end;
  finally
    Instance.Free;
  end;
end;

end.
