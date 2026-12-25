/// Converts between PHP values and Variants.
unit PhpExt.Components.VariantValues;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Types, PhpExt.Core.Signature;

/// Coerces an argument to the declared parameter type; null stays null.
function ToVariant(const Value: TPhpValue; Kind: TPhpType): Variant;
function FromVariant(const Value: Variant): TPhpValue;

implementation

uses
  {$IFNDEF FPC}System.SysUtils, System.Variants{$ELSE}SysUtils, Variants{$ENDIF};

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

function FromVariant(const Value: Variant): TPhpValue;
begin
  case VarType(Value) and varTypeMask of
    varEmpty, varNull: Result := TPhpValue.Null;
    varBoolean: Result := TPhpValue.FromBool(Value);
    varSmallint, varInteger, varShortInt, varByte, varWord, varLongWord, varInt64:
      Result := TPhpValue.FromInt(Value);
    varSingle, varDouble, varCurrency, varDate: Result := TPhpValue.FromFloat(Value);
  else
    Result := TPhpValue.FromString(UTF8Encode(VarToStr(Value)));
  end;
end;

end.
