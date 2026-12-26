/// Typed access to declared properties. Valid during the current call only.
unit PhpExt.Components.PHPPropertyValues;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Properties, PhpExt.Components.ClassProperty;

type
  TClassPropertyArray = array of TClassProperty;

  TPHPPropertyValues = class
  private
    FProperties: IPhpProperties;
    FDeclared: TClassPropertyArray;
    function Declared(const Name: string): TClassProperty;
    function GetValue(const Name: string): Variant;
    procedure SetValue(const Name: string; const Value: Variant);
  public
    constructor Create(const AProperties: IPhpProperties;
      const ADeclared: TClassPropertyArray);
    /// A declared property, typed by its PropertyType.
    property Values[const Name: string]: Variant read GetValue write SetValue; default;
  end;

implementation

uses
  {$IFNDEF FPC}System.Variants{$ELSE}Variants{$ENDIF},
  PhpExt.Core.Signature, PhpExt.Core.ExtensionError;

constructor TPHPPropertyValues.Create(const AProperties: IPhpProperties;
  const ADeclared: TClassPropertyArray);
begin
  inherited Create;
  FProperties := AProperties;
  FDeclared := ADeclared;
end;

function TPHPPropertyValues.Declared(const Name: string): TClassProperty;
var
  I: Integer;
begin
  for I := 0 to High(FDeclared) do
    if FDeclared[I].Name = Name then
      Exit(FDeclared[I]);
  raise EPhpExtension.CreateFmt('Unknown property %s', [Name]);
end;

function TPHPPropertyValues.GetValue(const Name: string): Variant;
var
  Key: RawByteString;
begin
  Key := UTF8Encode(Name);
  case Declared(Name).PropertyType of
    ptInt: Result := FProperties.GetInt(Key);
    ptFloat: Result := FProperties.GetFloat(Key);
    ptBool: Result := FProperties.GetBool(Key);
  else
  {$IFDEF FPC}
    Result := string(AnsiString(FProperties.GetString(Key)));
  {$ELSE}
    Result := UTF8ToString(FProperties.GetString(Key));
  {$ENDIF}
  end;
end;

procedure TPHPPropertyValues.SetValue(const Name: string; const Value: Variant);
var
  Key: RawByteString;
begin
  Key := UTF8Encode(Name);
  case Declared(Name).PropertyType of
    ptInt: FProperties.SetInt(Key, Value);
    ptFloat: FProperties.SetFloat(Key, Value);
    ptBool: FProperties.SetBool(Key, Value);
  else
    FProperties.SetString(Key, UTF8Encode(VarToStr(Value)));
  end;
end;

end.
