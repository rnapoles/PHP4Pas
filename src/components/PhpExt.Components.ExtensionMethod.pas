/// Adapts a TPHPClassMethod to the core method callback.
unit PhpExt.Components.ExtensionMethod;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Core.Types, PhpExt.Core.ArgumentList, PhpExt.Core.PhpObject,
  PhpExt.Components.ClassProperties, PhpExt.Components.PHPClassMethod;

type
  TExtensionMethod = class(TComponent)
  private
    FTarget: TPHPClassMethod;
    FProperties: TClassProperties;
  public
    constructor Create(AOwner: TComponent; ATarget: TPHPClassMethod;
      AProperties: TClassProperties); reintroduce;
    function Invoke(const Target: IPhpObject; const Args: IArgumentList): TPhpValue;
  end;

implementation

uses
  {$IFNDEF FPC}System.Variants{$ELSE}Variants{$ENDIF},
  PhpExt.Components.ArgumentBinder, PhpExt.Components.VariantValues,
  PhpExt.Components.PHPClassInstance;

constructor TExtensionMethod.Create(AOwner: TComponent; ATarget: TPHPClassMethod;
  AProperties: TClassProperties);
begin
  inherited Create(AOwner);
  FTarget := ATarget;
  FProperties := AProperties;
end;

function TExtensionMethod.Invoke(const Target: IPhpObject;
  const Args: IArgumentList): TPhpValue;
var
  Instance: TPHPClassInstance;
  Returned: Variant;
begin
  Instance := TPHPClassInstance.Create(Target, FProperties);
  try
    BindArguments(FTarget.Parameters, Args);
    Returned := Null;
    FTarget.OnExecute(FTarget, Instance, FTarget.Parameters, Returned);
    Result := FromVariant(Returned);
  finally
    Instance.Free;
  end;
end;

end.
