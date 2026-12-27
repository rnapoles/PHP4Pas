/// Engine-independent values and limits.
unit PhpExt.Core.Types;

{$I ../PhpExt.inc}

interface

const
  MaxStringBytes = 16 * 1024 * 1024;
  MaxArrayItems = 100000;  { total items of one value, nested ones included }
  MaxArrayDepth = 32;

type
  TPhpValueKind = (pvNull, pvBool, pvInt, pvFloat, pvString, pvArray, pvCallable, pvObject);

  TPhpValue = record
    Kind: TPhpValueKind;
    Int: Int64;            { also holds booleans }
    Float: Double;
    Str: RawByteString;
    Ref: IInterface;       { array, callable or object; see PhpArray, PhpCallable, PhpObjectRef }
    class function Null: TPhpValue; static;
    class function FromBool(Value: Boolean): TPhpValue; static;
    class function FromInt(Value: Int64): TPhpValue; static;
    class function FromFloat(Value: Double): TPhpValue; static;
    class function FromString(const Value: RawByteString): TPhpValue; static;
    class function FromReference(AKind: TPhpValueKind;
      const Value: IInterface): TPhpValue; static;
  end;

implementation

class function TPhpValue.Null: TPhpValue;
begin
  Result.Kind := pvNull;
  Result.Int := 0;
  Result.Float := 0;
  Result.Str := '';
  Result.Ref := nil;
end;

class function TPhpValue.FromBool(Value: Boolean): TPhpValue;
begin
  Result := Null;
  Result.Kind := pvBool;
  Result.Int := Ord(Value);
end;

class function TPhpValue.FromInt(Value: Int64): TPhpValue;
begin
  Result := Null;
  Result.Kind := pvInt;
  Result.Int := Value;
end;

class function TPhpValue.FromFloat(Value: Double): TPhpValue;
begin
  Result := Null;
  Result.Kind := pvFloat;
  Result.Float := Value;
end;

class function TPhpValue.FromString(const Value: RawByteString): TPhpValue;
begin
  Result := Null;
  Result.Kind := pvString;
  Result.Str := Value;
end;

class function TPhpValue.FromReference(AKind: TPhpValueKind;
  const Value: IInterface): TPhpValue;
begin
  Result := Null;
  Result.Kind := AKind;
  Result.Ref := Value;
end;

end.
