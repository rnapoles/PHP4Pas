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
  public
    constructor Create(ACollection: TCollection); override;
    procedure Assign(Source: TPersistent); override;
    /// Value converted to PropertyType. Raises when the text does not fit.
    function DefaultValue: TPhpValue;
  published
    /// ptString, ptInt, ptFloat or ptBool. PHP enforces it.
    property PropertyType: TPhpType read FPropertyType write FPropertyType default ptString;
    property Visibility: TVisibility read FVisibility write FVisibility default viPublic;
  end;

implementation

uses
  PhpExt.Core.ExtensionError, PhpExt.Embed.ScalarText;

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
  end;
end;

function TClassProperty.DefaultValue: TPhpValue;
var
  Text: RawByteString;

  procedure Require(Kind: TPhpValueKind);
  begin
    Result := TextToScalar(Kind, Text);
    if Result.Kind <> Kind then
      raise EPhpExtension.CreateFmt('Property %s: invalid default value', [Name]);
  end;

begin
  Text := UTF8Encode(AsString);
  case FPropertyType of
    ptString: Result := TPhpValue.FromString(Text);
    ptBool: Result := TPhpValue.FromBool(AsBoolean);
    ptInt:
      begin
        if Text = '' then
          Text := '0';
        Require(pvInt);
      end;
    ptFloat:
      begin
        if Text = '' then
          Text := '0';
        Require(pvFloat);
      end;
  else
    raise EPhpExtension.CreateFmt('Property %s: unsupported type', [Name]);
  end;
end;

end.
