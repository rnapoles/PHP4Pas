/// One property of a TPHPClass.
unit PhpExt.Components.ClassProperty;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Core.Types, PhpExt.Core.Signature, PhpExt.Core.Members,
  PhpExt.Components.ValueItem;

type
  /// Name, Value and the As... accessors come from TPHPValueItem.
  TClassProperty = class(TPHPValueItem)
  private
    FPropertyType: TPhpType;
    FVisibility: TVisibility;
    FIsStatic: Boolean;
  public
    constructor Create(ACollection: TCollection); override;
    procedure Assign(Source: TPersistent); override;
    /// Value converted to PropertyType. Raises when the text does not fit.
    function DefaultValue: TPhpValue;
  published
    /// ptString, ptInt, ptFloat or ptBool. PHP enforces it.
    property PropertyType: TPhpType read FPropertyType write FPropertyType default ptString;
    property Visibility: TVisibility read FVisibility write FVisibility default viPublic;
    property IsStatic: Boolean read FIsStatic write FIsStatic default False;
  end;

implementation

uses
  PhpExt.Core.ExtensionError, PhpExt.Components.DeclaredValue;

constructor TClassProperty.Create(ACollection: TCollection);
begin
  inherited;
  FPropertyType := ptString;
  FVisibility := viPublic;
end;

procedure TClassProperty.Assign(Source: TPersistent);
begin
  inherited;
  if Source is TClassProperty then
  begin
    FPropertyType := TClassProperty(Source).FPropertyType;
    FVisibility := TClassProperty(Source).FVisibility;
    FIsStatic := TClassProperty(Source).FIsStatic;
  end;
end;

function TClassProperty.DefaultValue: TPhpValue;
begin
  if not (FPropertyType in [ptString, ptBool, ptInt, ptFloat]) then
    raise EPhpExtension.CreateFmt('Property %s: unsupported type', [Name]);
  if not TryTextToDeclared(FPropertyType, AsString, Result) then
    raise EPhpExtension.CreateFmt('Property %s: invalid default value', [Name]);
end;

end.
