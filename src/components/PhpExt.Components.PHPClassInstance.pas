/// The PHP object a method was called on. Valid during that call only.
unit PhpExt.Components.PHPClassInstance;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.PhpObject, PhpExt.Components.ClassProperties;

type
  TPHPClassInstance = class
  private
    FObject: IPhpObject;
    FDeclared: TClassProperties;
    function GetValue(const Name: string): Variant;
    procedure SetValue(const Name: string; const Value: Variant);
  public
    constructor Create(const AObject: IPhpObject; ADeclared: TClassProperties);
    /// A declared property, typed by its PropertyType.
    property Values[const Name: string]: Variant read GetValue write SetValue; default;
    property PhpObject: IPhpObject read FObject;
  end;

implementation

uses
  {$IFNDEF FPC}System.Variants{$ELSE}Variants{$ENDIF},
  PhpExt.Core.Signature, PhpExt.Core.ExtensionError,
  PhpExt.Components.ClassProperty;

constructor TPHPClassInstance.Create(const AObject: IPhpObject;
  ADeclared: TClassProperties);
begin
  inherited Create;
  FObject := AObject;
  FDeclared := ADeclared;
end;

function Declared(Properties: TClassProperties; const Name: string): TClassProperty;
begin
  Result := Properties.ByName(Name);
  if Result = nil then
    raise EPhpExtension.CreateFmt('Unknown property %s', [Name]);
end;

function TPHPClassInstance.GetValue(const Name: string): Variant;
var
  Key: RawByteString;
begin
  Key := UTF8Encode(Name);
  case Declared(FDeclared, Name).PropertyType of
    ptInt: Result := FObject.GetInt(Key);
    ptFloat: Result := FObject.GetFloat(Key);
    ptBool: Result := FObject.GetBool(Key);
  else
  {$IFDEF FPC}
    Result := string(AnsiString(FObject.GetString(Key)));
  {$ELSE}
    Result := UTF8ToString(FObject.GetString(Key));
  {$ENDIF}
  end;
end;

procedure TPHPClassInstance.SetValue(const Name: string; const Value: Variant);
var
  Key: RawByteString;
begin
  Key := UTF8Encode(Name);
  case Declared(FDeclared, Name).PropertyType of
    ptInt: FObject.SetInt(Key, Value);
    ptFloat: FObject.SetFloat(Key, Value);
    ptBool: FObject.SetBool(Key, Value);
  else
    FObject.SetString(Key, UTF8Encode(VarToStr(Value)));
  end;
end;

end.
