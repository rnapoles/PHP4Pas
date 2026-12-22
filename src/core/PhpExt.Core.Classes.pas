/// Engine-independent declaration of PHP classes implemented in Pascal.
/// State lives in private PHP properties, so PHP owns its lifetime.
unit PhpExt.Core.Classes;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Generics.Collections{$ELSE}Generics.Collections{$ENDIF},
  PhpExt.Core.Types, PhpExt.Core.Registry;

type
  IPhpObject = interface
    ['{0C6B8A51-64B3-4C8E-9E0A-5A2B39A0D7F2}']
    function GetInt(const Name: RawByteString): Int64;
    function GetString(const Name: RawByteString): RawByteString;
    procedure SetInt(const Name: RawByteString; Value: Int64);
    procedure SetString(const Name, Value: RawByteString);
  end;

  TPhpMethod = function(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;

  TMethodDefinition = class
  public
    Signature: TFunctionDefinition;
    Handler: TPhpMethod;
    destructor Destroy; override;
  end;

  TPropertyDefinition = record
    Name: RawByteString;
    Default: TPhpValue;
  end;

  TClassDefinition = class
  private
    FName: RawByteString;
    FMethods: TObjectList<TMethodDefinition>;
    FProperties: TList<TPropertyDefinition>;
  public
    Entry: Pointer; { zend_class_entry, set at module startup }
    constructor Create(const AName: RawByteString);
    destructor Destroy; override;
    procedure AddProperty(const AName: RawByteString; const Default: TPhpValue);
    procedure AddMethod(const AName: RawByteString;
      const Params: array of RawByteString; Handler: TPhpMethod);
    function FindMethod(const AName: RawByteString): TMethodDefinition;
    property Name: RawByteString read FName;
    property Methods: TObjectList<TMethodDefinition> read FMethods;
    property Properties: TList<TPropertyDefinition> read FProperties;
  end;

  TClassRegistry = class
  private
    FItems: TObjectList<TClassDefinition>;
  public
    constructor Create;
    destructor Destroy; override;
    function Add(const Name: RawByteString): TClassDefinition;
    function FindByEntry(Entry: Pointer): TClassDefinition;
    property Items: TObjectList<TClassDefinition> read FItems;
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};

destructor TMethodDefinition.Destroy;
begin
  Signature.Free;
  inherited;
end;

constructor TClassDefinition.Create(const AName: RawByteString);
begin
  inherited Create;
  if not IsValidPhpIdentifier(AName) then
    raise EPhpExtension.Create('Invalid class name');
  FName := AName;
  FMethods := TObjectList<TMethodDefinition>.Create(True);
  FProperties := TList<TPropertyDefinition>.Create;
end;

destructor TClassDefinition.Destroy;
begin
  FProperties.Free;
  FMethods.Free;
  inherited;
end;

procedure TClassDefinition.AddProperty(const AName: RawByteString;
  const Default: TPhpValue);
var
  Item: TPropertyDefinition;
begin
  if not IsValidPhpIdentifier(AName) then
    raise EPhpExtension.Create('Invalid property name');
  if not (Default.Kind in [pvNull, pvInt, pvString]) then
    raise EPhpExtension.Create('Property default must be null, int or string');
  for Item in FProperties do
    if Item.Name = AName then
      raise EPhpExtension.Create('Duplicate property name');
  Item.Name := AName;
  Item.Default := Default;
  FProperties.Add(Item);
end;

procedure TClassDefinition.AddMethod(const AName: RawByteString;
  const Params: array of RawByteString; Handler: TPhpMethod);
var
  Method: TMethodDefinition;
  I: Integer;
begin
  if not IsValidPhpIdentifier(AName) or (FindMethod(AName) <> nil) then
    raise EPhpExtension.Create('Invalid or duplicate method name');
  if not Assigned(Handler) then
    raise EPhpExtension.Create('Method handler is required');
  for I := 0 to High(Params) do
    if not IsValidPhpIdentifier(Params[I]) then
      raise EPhpExtension.Create('Invalid parameter name');
  Method := TMethodDefinition.Create;
  Method.Handler := Handler;
  Method.Signature := TFunctionDefinition.Create;
  Method.Signature.Name := AName;
  SetLength(Method.Signature.Params, Length(Params));
  for I := 0 to High(Params) do
    Method.Signature.Params[I] := Params[I];
  FMethods.Add(Method);
end;

function TClassDefinition.FindMethod(const AName: RawByteString): TMethodDefinition;
var
  Method: TMethodDefinition;
begin
  Result := nil;
  for Method in FMethods do
    if SameText(string(Method.Signature.Name), string(AName)) then
      Exit(Method);
end;

constructor TClassRegistry.Create;
begin
  inherited Create;
  FItems := TObjectList<TClassDefinition>.Create(True);
end;

destructor TClassRegistry.Destroy;
begin
  FItems.Free;
  inherited;
end;

function TClassRegistry.Add(const Name: RawByteString): TClassDefinition;
var
  Item: TClassDefinition;
begin
  for Item in FItems do
    if SameText(string(Item.Name), string(Name)) then
      raise EPhpExtension.Create('Duplicate class name');
  Result := TClassDefinition.Create(Name);
  FItems.Add(Result);
end;

function TClassRegistry.FindByEntry(Entry: Pointer): TClassDefinition;
var
  Item: TClassDefinition;
begin
  Result := nil;
  for Item in FItems do
    if Item.Entry = Entry then
      Exit(Item);
end;

end.
