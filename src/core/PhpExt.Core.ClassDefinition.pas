/// Declaration of one PHP class or interface implemented in Pascal.
unit PhpExt.Core.ClassDefinition;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Generics.Collections{$ELSE}Generics.Collections{$ENDIF},
  PhpExt.Core.Types,
  PhpExt.Core.Signature,
  PhpExt.Core.Callbacks,
  PhpExt.Core.Members,
  PhpExt.Core.MethodDefinition;


type
  TClassDefinition = class
  private
    FName: RawByteString;
    FKind: TClassKind;
    FParent: TClassDefinition;
    FBuiltInParent: TBuiltInParent;
    FInterfaces: TList<TClassDefinition>;
    FConstants: TList<TClassConstantDefinition>;
    FProperties: TList<TPropertyDefinition>;
    FMethods: TObjectList<TMethodDefinition>;
    function NewMethod(const AName: RawByteString; const Params: array of TPhpParam;
      Returns: TPhpType; ReturnNullable: Boolean; Visibility: TVisibility): TMethodDefinition;
    procedure Store(const Item: TPropertyDefinition);
    procedure RequireKind(Expected: TClassKind);
  public
    Entry: Pointer; { zend_class_entry, set at module startup }
    constructor Create(const AName: RawByteString; AKind: TClassKind = ckClass);
    destructor Destroy; override;

    /// Parents and interfaces must be added to the registry before this class.
    procedure Extends(AParent: TClassDefinition);
    procedure ExtendsBuiltIn(AParent: TBuiltInParent);
    /// For a class: implements. For an interface: extends.
    procedure AddInterface(AInterface: TClassDefinition);
    /// Public constant: null, bool, int, float or string.
    procedure AddConstant(const AName: RawByteString; const Value: TPhpValue);
    procedure AddProperty(const AName: RawByteString; const Default: TPhpValue;
      Visibility: TVisibility = viPrivate; IsStatic: Boolean = False);
    /// Kind is mixed, bool, int, float, string or array (arrays: nullable, null).
    procedure AddTypedProperty(const AName: RawByteString; Kind: TPhpType;
      const Default: TPhpValue; Visibility: TVisibility = viPublic;
      Nullable: Boolean = False; IsStatic: Boolean = False);
    /// Declares the slot used by IPhpObject.AttachNative.
    procedure EnableNative;
    procedure AddMethod(const AName: RawByteString; const Params: array of TPhpParam;
      Returns: TPhpType; Handler: TPhpMethod; ReturnNullable: Boolean = False;
      Visibility: TVisibility = viPublic);
    /// An instance method implemented by an application object.
    procedure AddEventMethod(const AName: RawByteString;
      const Params: array of TPhpParam; Returns: TPhpType; Event: TPhpMethodEvent;
      ReturnNullable: Boolean = False);
    procedure AddStaticMethod(const AName: RawByteString;
      const Params: array of TPhpParam; Returns: TPhpType; Handler: TPhpStaticMethod;
      ReturnNullable: Boolean = False; Visibility: TVisibility = viPublic);
    /// A static method implemented by an application object.
    procedure AddStaticEventMethod(const AName: RawByteString;
      const Params: array of TPhpParam; Returns: TPhpType; Event: TPhpStaticEvent;
      ReturnNullable: Boolean = False);
    /// Interface method.
    procedure AddAbstractMethod(const AName: RawByteString;
      const Params: array of TPhpParam; Returns: TPhpType;
      ReturnNullable: Boolean = False);

    { Own members only; inherited ones are reached through Parent. }
    function FindMethod(const AName: RawByteString): TMethodDefinition;
    function FindProperty(const AName: RawByteString; out Item: TPropertyDefinition): Boolean;
    /// True when the class descends from a PHP exception.
    function IsThrowable: Boolean;

    property Name: RawByteString read FName;
    property Kind: TClassKind read FKind;
    property Parent: TClassDefinition read FParent;
    property BuiltInParent: TBuiltInParent read FBuiltInParent;
    property Interfaces: TList<TClassDefinition> read FInterfaces;
    property Constants: TList<TClassConstantDefinition> read FConstants;
    property Properties: TList<TPropertyDefinition> read FProperties;
    property Methods: TObjectList<TMethodDefinition> read FMethods;
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.ExtensionError;

constructor TClassDefinition.Create(const AName: RawByteString; AKind: TClassKind);
begin
  inherited Create;
  if not IsValidPhpIdentifier(AName) then
    raise EPhpExtension.Create('Invalid class name');
  FName := AName;
  FKind := AKind;
  FInterfaces := TList<TClassDefinition>.Create;
  FConstants := TList<TClassConstantDefinition>.Create;
  FProperties := TList<TPropertyDefinition>.Create;
  FMethods := TObjectList<TMethodDefinition>.Create(True);
end;

destructor TClassDefinition.Destroy;
begin
  FMethods.Free;
  FProperties.Free;
  FConstants.Free;
  FInterfaces.Free;
  inherited;
end;

procedure TClassDefinition.RequireKind(Expected: TClassKind);
begin
  if FKind <> Expected then
    raise EPhpExtension.Create('Not allowed for this kind of class');
end;

procedure TClassDefinition.Extends(AParent: TClassDefinition);
begin
  RequireKind(ckClass);
  if (AParent = nil) or (AParent = Self) or (AParent.Kind <> ckClass) or
    (FParent <> nil) or (FBuiltInParent <> bpNone) then
    raise EPhpExtension.Create('Invalid parent class');
  FParent := AParent;
end;

procedure TClassDefinition.ExtendsBuiltIn(AParent: TBuiltInParent);
begin
  RequireKind(ckClass);
  if (FParent <> nil) or (FBuiltInParent <> bpNone) then
    raise EPhpExtension.Create('A class has one parent');
  FBuiltInParent := AParent;
end;

procedure TClassDefinition.AddInterface(AInterface: TClassDefinition);
begin
  if (AInterface = nil) or (AInterface = Self) or (AInterface.Kind <> ckInterface) or
    (FInterfaces.IndexOf(AInterface) >= 0) then
    raise EPhpExtension.Create('Invalid interface');
  FInterfaces.Add(AInterface);
end;

procedure TClassDefinition.AddConstant(const AName: RawByteString;
  const Value: TPhpValue);
var
  Item: TClassConstantDefinition;
begin
  if not IsValidPhpIdentifier(AName) or SameText(string(AName), 'class') then
    raise EPhpExtension.Create('Invalid constant name');
  if not (Value.Kind in [pvNull, pvBool, pvInt, pvFloat, pvString]) then
    raise EPhpExtension.Create('A constant must be a scalar value or null');
  for Item in FConstants do
    if Item.Name = AName then
      raise EPhpExtension.Create('Duplicate constant name');
  Item.Name := AName;
  Item.Value := Value;
  FConstants.Add(Item);
end;

procedure TClassDefinition.Store(const Item: TPropertyDefinition);
var
  Existing: TPropertyDefinition;
begin
  RequireKind(ckClass);
  if not IsValidPhpIdentifier(Item.Name) then
    raise EPhpExtension.Create('Invalid property name');
  if FindProperty(Item.Name, Existing) then
    raise EPhpExtension.Create('Duplicate property name');
  FProperties.Add(Item);
end;

procedure TClassDefinition.AddProperty(const AName: RawByteString;
  const Default: TPhpValue; Visibility: TVisibility; IsStatic: Boolean);
var
  Item: TPropertyDefinition;
begin
  if not (Default.Kind in [pvNull, pvBool, pvInt, pvFloat, pvString]) then
    raise EPhpExtension.Create('Property default must be a scalar value or null');
  Item.Name := AName;
  Item.Kind := ptNone;
  Item.Nullable := False;
  Item.IsStatic := IsStatic;
  Item.Visibility := Visibility;
  Item.Default := Default;
  Store(Item);
end;

procedure TClassDefinition.AddTypedProperty(const AName: RawByteString;
  Kind: TPhpType; const Default: TPhpValue; Visibility: TVisibility;
  Nullable: Boolean; IsStatic: Boolean);
var
  Item: TPropertyDefinition;
begin
  if not (Kind in [ptMixed, ptBool, ptInt, ptFloat, ptString, ptArray]) then
    raise EPhpExtension.Create('Unsupported property type');
  if not (Default.Kind in [pvNull, pvBool, pvInt, pvFloat, pvString]) or
    not Accepts(Kind, Nullable, Default) then
    raise EPhpExtension.Create('Default does not match the property type');
  Item.Name := AName;
  Item.Kind := Kind;
  Item.Nullable := Nullable;
  Item.IsStatic := IsStatic;
  Item.Visibility := Visibility;
  Item.Default := Default;
  if (Kind = ptFloat) and (Default.Kind = pvInt) then
    Item.Default := TPhpValue.FromFloat(Default.Int);
  Store(Item);
end;

procedure TClassDefinition.EnableNative;
begin
  AddProperty(NativeProperty, TPhpValue.Null);
end;

{ The caller adds the result to FMethods once its handler is set. }
function TClassDefinition.NewMethod(const AName: RawByteString;
  const Params: array of TPhpParam; Returns: TPhpType; ReturnNullable: Boolean;
  Visibility: TVisibility): TMethodDefinition;
begin
  if FindMethod(AName) <> nil then
    raise EPhpExtension.Create('Duplicate method name');
  if SameText(string(AName), '__construct') and (Returns <> ptNone) then
    raise EPhpExtension.Create('A constructor cannot declare a return type');
  Result := TMethodDefinition.Create;
  try
    Result.Signature := TPhpSignature.Create(AName, Params, Returns, ReturnNullable);
    Result.Visibility := Visibility;
  except
    Result.Free;
    raise;
  end;
end;

procedure TClassDefinition.AddMethod(const AName: RawByteString;
  const Params: array of TPhpParam; Returns: TPhpType; Handler: TPhpMethod;
  ReturnNullable: Boolean; Visibility: TVisibility);
var
  Method: TMethodDefinition;
begin
  RequireKind(ckClass);
  if not Assigned(Handler) then
    raise EPhpExtension.Create('Method handler is required');
  Method := NewMethod(AName, Params, Returns, ReturnNullable, Visibility);
  Method.Handler := Handler;
  FMethods.Add(Method);
end;

procedure TClassDefinition.AddEventMethod(const AName: RawByteString;
  const Params: array of TPhpParam; Returns: TPhpType; Event: TPhpMethodEvent;
  ReturnNullable: Boolean);
var
  Method: TMethodDefinition;
begin
  RequireKind(ckClass);
  if not Assigned(Event) then
    raise EPhpExtension.Create('Method handler is required');
  Method := NewMethod(AName, Params, Returns, ReturnNullable, viPublic);
  Method.Event := Event;
  FMethods.Add(Method);
end;

procedure TClassDefinition.AddStaticMethod(const AName: RawByteString;
  const Params: array of TPhpParam; Returns: TPhpType; Handler: TPhpStaticMethod;
  ReturnNullable: Boolean; Visibility: TVisibility);
var
  Method: TMethodDefinition;
begin
  RequireKind(ckClass);
  if not Assigned(Handler) then
    raise EPhpExtension.Create('Method handler is required');
  Method := NewMethod(AName, Params, Returns, ReturnNullable, Visibility);
  Method.StaticHandler := Handler;
  Method.IsStatic := True;
  FMethods.Add(Method);
end;

procedure TClassDefinition.AddStaticEventMethod(const AName: RawByteString;
  const Params: array of TPhpParam; Returns: TPhpType; Event: TPhpStaticEvent;
  ReturnNullable: Boolean);
var
  Method: TMethodDefinition;
begin
  RequireKind(ckClass);
  if not Assigned(Event) then
    raise EPhpExtension.Create('Method handler is required');
  Method := NewMethod(AName, Params, Returns, ReturnNullable, viPublic);
  Method.StaticEvent := Event;
  Method.IsStatic := True;
  FMethods.Add(Method);
end;

procedure TClassDefinition.AddAbstractMethod(const AName: RawByteString;
  const Params: array of TPhpParam; Returns: TPhpType; ReturnNullable: Boolean);
var
  Method: TMethodDefinition;
begin
  RequireKind(ckInterface);
  Method := NewMethod(AName, Params, Returns, ReturnNullable, viPublic);
  Method.IsAbstract := True;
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

function TClassDefinition.FindProperty(const AName: RawByteString;
  out Item: TPropertyDefinition): Boolean;
var
  Candidate: TPropertyDefinition;
begin
  for Candidate in FProperties do
    if Candidate.Name = AName then
    begin
      Item := Candidate;
      Exit(True);
    end;
  Result := False;
end;

function TClassDefinition.IsThrowable: Boolean;
begin
  Result := (FBuiltInParent <> bpNone) or
    ((FParent <> nil) and FParent.IsThrowable);
end;

end.
