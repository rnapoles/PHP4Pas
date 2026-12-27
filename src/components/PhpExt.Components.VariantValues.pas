/// Converts between PHP values and Variants.
unit PhpExt.Components.VariantValues;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Types, PhpExt.Core.Signature, PhpExt.Core.PhpArray;

/// Coerces an argument to the declared parameter type; null stays null.
function ToVariant(const Value: TPhpValue; Kind: TPhpType): Variant;
/// Also accepts a one-dimensional variant array (a PHP list) and the result of
/// ArrayToVariant.
function FromVariant(const Value: Variant): TPhpValue;

/// Lets an event return an array: ReturnValue := ArrayToVariant(Items).
function ArrayToVariant(const Value: IPhpArray): Variant;

implementation

uses
  {$IFNDEF FPC}System.SysUtils, System.Variants{$ELSE}SysUtils, Variants{$ENDIF},
  PhpExt.Core.Arrays, PhpExt.Core.ExtensionError, PhpExt.Core.PhpObjectRef;

const
  MaxDepth = 32;

function ToVariant(const Value: TPhpValue; Kind: TPhpType): Variant;
var
  Text: string;
begin
  case Value.Kind of
    pvBool: Result := Value.Int <> 0;
    pvInt: Result := Value.Int;
    pvFloat: Result := Value.Float;
    pvString:
    {$IFDEF FPC}
      Result := string(AnsiString(Value.Str));
    {$ELSE}
      Result := UTF8ToString(Value.Str);
    {$ENDIF}
  else
    Result := Null;
  end;
  if VarIsNull(Result) then
    Exit;
  Text := VarToStr(Result);
  case Kind of
    ptString: Result := Text;
    ptInt:
      if Value.Kind = pvString then
        Result := StrToInt64Def(Text, 0)
      else if Value.Kind = pvFloat then
        Result := Int64(Trunc(Value.Float))
      else
        Result := Value.Int;
    ptFloat:
      if Value.Kind = pvString then
        Result := StrToFloatDef(Text, 0)
      else if Value.Kind <> pvFloat then
        Result := Value.Int + 0.0;
    ptBool:
      if Value.Kind = pvString then
        Result := (Text <> '') and (Text <> '0')
      else
        Result := (Value.Int <> 0) or (Value.Float <> 0);
  end;
end;

function ArrayToVariant(const Value: IPhpArray): Variant;
begin
  Result := IUnknown(Value);
end;

function Convert(const Value: Variant; Depth: Integer): TPhpValue; forward;

function ConvertList(const Value: Variant; Depth: Integer): TPhpValue;
var
  Items: IPhpArray;
  I: Integer;
begin
  if (Depth >= MaxDepth) or (VarArrayDimCount(Value) <> 1) then
    raise EPhpExtension.Create('Only lists nested up to 32 levels can be returned');
  Items := NewPhpArray;
  for I := VarArrayLowBound(Value, 1) to VarArrayHighBound(Value, 1) do
    Items.Append(Convert(Value[I], Depth + 1));
  Result := ArrayValue(Items);
end;

function ConvertReference(const Value: Variant): TPhpValue;
var
  Items: IPhpArray;
  Target: IPhpObjectRef;
begin
  if Supports(IUnknown(Value), IPhpObjectRef, Target) then
    Exit(ObjectValue(Target));
  if not Supports(IUnknown(Value), IPhpArray, Items) then
    raise EPhpExtension.Create('This object cannot be returned to PHP');
  Result := ArrayValue(Items);
end;

function Convert(const Value: Variant; Depth: Integer): TPhpValue;
begin
  if VarIsArray(Value) then
    Exit(ConvertList(Value, Depth));
  case VarType(Value) and varTypeMask of
    varEmpty, varNull: Result := TPhpValue.Null;
    varUnknown: Result := ConvertReference(Value);
    varBoolean: Result := TPhpValue.FromBool(Value);
    varSmallint, varInteger, varShortInt, varByte, varWord, varLongWord, varInt64:
      Result := TPhpValue.FromInt(Value);
    varSingle, varDouble, varCurrency, varDate: Result := TPhpValue.FromFloat(Value);
  else
    Result := TPhpValue.FromString(UTF8Encode(VarToStr(Value)));
  end;
end;

function FromVariant(const Value: Variant): TPhpValue;
begin
  Result := Convert(Value, 0);
end;

end.
