/// A PHP constant.
unit PhpExt.Components.Constant;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Core.Types, PhpExt.Core.Signature, PhpExt.Components.ValueItem;

type
  TPHPConstant = class(TPHPValueItem)
  private
    FConstantType: TPhpType;
  public
    constructor Create(ACollection: TCollection); override;
    procedure Assign(Source: TPersistent); override;
    /// For modules, classes and interfaces. A typed value set in code wins;
    /// text is converted to ConstantType. Raises when it does not fit.
    function ConstantValue: TPhpValue;
  published
    /// ptString, ptInt, ptFloat or ptBool.
    property ConstantType: TPhpType read FConstantType write FConstantType default ptString;
  end;

implementation

uses
  PhpExt.Core.ExtensionError, PhpExt.Components.DeclaredValue;

constructor TPHPConstant.Create(ACollection: TCollection);
begin
  inherited;
  FConstantType := ptString;
end;

procedure TPHPConstant.Assign(Source: TPersistent);
begin
  inherited;
  if Source is TPHPConstant then
    FConstantType := TPHPConstant(Source).FConstantType;
end;

function TPHPConstant.ConstantValue: TPhpValue;
begin
  if Named.Assigned and (Named.Value.Kind in [pvBool, pvInt, pvFloat]) then
    Exit(Named.Value);
  if not TryTextToDeclared(FConstantType, AsString, Result) then
    raise EPhpExtension.CreateFmt('Constant %s: invalid value', [Name]);
end;

end.
