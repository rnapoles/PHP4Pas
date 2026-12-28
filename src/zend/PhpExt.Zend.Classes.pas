/// Registers Pascal classes and interfaces as internal PHP ones.
unit PhpExt.Zend.Classes;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.ClassRegistry,
  PhpExt.Zend.Abi,
  PhpExt.Zend.Api;


/// Call during module startup, after ValidateClasses. Classes must outlive the module.
procedure RegisterClasses(const Api: TZendClassApi; Classes: TClassRegistry;
  Handler: TZifHandler);

implementation

uses
  {$IFNDEF FPC}System.Generics.Collections{$ELSE}Generics.Collections{$ENDIF},
  PhpExt.Core.Types, PhpExt.Core.Signature, PhpExt.Core.Members,
  PhpExt.Core.ClassDefinition, PhpExt.Zend.FunctionTable;

type
  TClassBuffer = array[0..ClassBufferSize - 1] of Byte;

const
  AccessFlags: array[TVisibility] of Cardinal =
    (ZendAccPublic, ZendAccProtected, ZendAccPrivate);
  PropertyMasks: array[TPhpType] of Cardinal = (0, MayBeAny, MayBeBool, MayBeLong,
    MayBeDouble, MayBeString, MayBeArray, 0, 0);

var
  GApi: TZendClassApi;
  GHandler: TZifHandler;
  GTables: TObjectList<TFunctionTable>;

function Intern(const Text: RawByteString): PZendString;
begin
  Result := GApi.InternString(PAnsiChar(Text), Length(Text), True);
end;

function BuildTable(Definition: TClassDefinition): TFunctionTable;
var
  Signatures: array of TPhpSignature;
  Flags: array of Cardinal;
  I: Integer;
begin
  Signatures := nil;
  SetLength(Signatures, Definition.Methods.Count);
  Flags := nil;
  SetLength(Flags, Definition.Methods.Count);
  for I := 0 to High(Signatures) do
    with Definition.Methods[I] do
    begin
      Signatures[I] := Signature;
      Flags[I] := AccessFlags[Visibility];
      if IsStatic then
        Flags[I] := Flags[I] or ZendAccStatic;
      if IsAbstract then
        Flags[I] := Flags[I] or ZendAccAbstract;
    end;
  Result := TFunctionTable.Create(Signatures, Flags, GHandler);
  GTables.Add(Result);
end;

{ Internal classes may only hold interned, not reference counted, strings. }
procedure DeclareProperty(Ce: Pointer; const Item: TPropertyDefinition);
var
  Value: TZval;
  Kind: TZendType;
  Access: Cardinal;
begin
  Value := Default(TZval);
  case Item.Default.Kind of
    pvBool:
      if Item.Default.Int <> 0 then
        Value.TypeInfo := IS_TRUE
      else
        Value.TypeInfo := IS_FALSE;
    pvInt:
      begin
        Value.TypeInfo := IS_LONG;
        Value.Value.Lval := Item.Default.Int;
      end;
    pvFloat:
      begin
        Value.TypeInfo := IS_DOUBLE;
        Value.Value.Dval := Item.Default.Float;
      end;
    pvString:
      begin
        Value.TypeInfo := IS_STRING;
        Value.Value.Ptr := Intern(Item.Default.Str);
      end;
  else
    Value.TypeInfo := IS_NULL;
  end;
  Kind := Default(TZendType);
  Kind.TypeMask := PropertyMasks[Item.Kind];
  if Item.Nullable then
    Kind.TypeMask := Kind.TypeMask or MayBeNull;
  Access := AccessFlags[Item.Visibility];
  if Item.IsStatic then
    Access := Access or ZendAccStatic;
  GApi.DeclareProperty(Ce, Intern(Item.Name), @Value, Access, nil, Kind);
end;

procedure DeclareConstant(Ce: Pointer; const Item: TClassConstantDefinition);
var
  Name: PAnsiChar;
  Len: NativeUInt;
begin
  Name := PAnsiChar(Item.Name);
  Len := Length(Item.Name);
  case Item.Value.Kind of
    pvBool: GApi.ConstantBool(Ce, Name, Len, Item.Value.Int <> 0);
    pvInt: GApi.ConstantLong(Ce, Name, Len, Item.Value.Int);
    pvFloat: GApi.ConstantDouble(Ce, Name, Len, Item.Value.Float);
    pvString: GApi.ConstantString(Ce, Name, Len, PAnsiChar(Item.Value.Str),
      Length(Item.Value.Str));
  else
    GApi.ConstantNull(Ce, Name, Len);
  end;
end;

function ParentEntry(Definition: TClassDefinition): Pointer;
begin
  case Definition.BuiltInParent of
    bpException: Result := GApi.ExceptionClass^;
    bpRuntimeException: Result := GApi.RuntimeClass^;
    bpInvalidArgumentException: Result := GApi.InvalidArgumentClass^;
    bpOverflowException: Result := GApi.OverflowClass^;
    bpLogicException: Result := GApi.LogicClass^;
  else
    if Definition.Parent <> nil then
      Result := Definition.Parent.Entry
    else
      Result := nil;
  end;
end;

procedure RegisterOne(Definition: TClassDefinition);
var
  Buffer: TClassBuffer;
  Contract: TClassDefinition;
  Constant_: TClassConstantDefinition;
  Item: TPropertyDefinition;
begin
  Buffer := Default(TClassBuffer);
  PPointer(@Buffer[ClassNameOffset])^ := Intern(Definition.Name);
  PPointer(@Buffer[ClassFunctionsOffset])^ := BuildTable(Definition).First;
{$IFDEF PHP830} { earlier releases assign the handlers themselves }
  PPointer(@Buffer[ClassHandlersOffset])^ := GApi.StdHandlers;
{$ENDIF}

  if Definition.Kind = ckInterface then
    Definition.Entry := GApi.RegisterInterface(@Buffer)
  else
    Definition.Entry := GApi.RegisterClass(@Buffer, ParentEntry(Definition));

  for Constant_ in Definition.Constants do
    DeclareConstant(Definition.Entry, Constant_);
  for Item in Definition.Properties do
    DeclareProperty(Definition.Entry, Item);
  for Contract in Definition.Interfaces do
    GApi.ImplementInterface(Definition.Entry, 1, Contract.Entry);
end;

procedure RegisterClasses(const Api: TZendClassApi; Classes: TClassRegistry;
  Handler: TZifHandler);
var
  Definition: TClassDefinition;
begin
  GApi := Api;
  Move(GApi.InternStringVariable^, GApi, SizeOf(Pointer)); { the first field }
  GHandler := Handler;
  for Definition in Classes.Items do
    RegisterOne(Definition);
end;

initialization
  GTables := TObjectList<TFunctionTable>.Create(True);

finalization
  GTables.Free;

end.
