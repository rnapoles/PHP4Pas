/// Converts between zvals and engine-independent Pascal values.
unit PhpExt.Zend.Marshal;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Types, PhpExt.Core.Signature, PhpExt.Zend.Abi, PhpExt.Zend.Api,
  PhpExt.Core.ArgumentList;

type
  TPhpValues = array of TPhpValue;
  TPresence = array of Boolean;
  TCallableReader = function(Source: PZval): TPhpValue;

/// Copies at most Declared + 1 arguments; one extra is enough to reject a call.
procedure ReadArguments(const Api: TZendApi; ExecuteData: PZendExecuteData;
  Signature: TPhpSignature; out Values: TPhpValues; out Present: TPresence);

/// Converts one zval, with the same limits as an argument.
function ZvalToValue(const Api: TZendApi; Source: PZval): TPhpValue;

/// Supplies the conversion used for parameters declared as callable.
procedure UseCallableReader(Reader: TCallableReader);

/// Raises when a value is too large or too deep to hand to the engine.
procedure ValidateValue(const Value: TPhpValue);

/// Target must not hold a value that still needs releasing.
procedure WriteValue(const Api: TZendApi; Target: PZval; const Value: TPhpValue);

procedure WriteReferences(const Api: TZendApi; ExecuteData: PZendExecuteData;
  const Args: IArgumentList);

function ZendStringToRaw(Source: PZendString): RawByteString;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.SafeMath, PhpExt.Core.Arrays,
  PhpExt.Core.ExtensionError, PhpExt.Core.ArgumentError, PhpExt.Core.PhpArray, PhpExt.Zend.ZvalHolder;

const
  { sizeof(zend_execute_data) rounded up to whole zval slots }
  CallFrameSlots = (SizeOf(TZendExecuteData) + SizeOf(TZval) - 1) div SizeOf(TZval);

var
  GCallableReader: TCallableReader = nil;

type
  { limits shared by all parts of one value, so nesting cannot multiply them }
  TBudget = record
    Items, Bytes: Int64;
  end;

procedure NewBudget(out Budget: TBudget);
begin
  Budget.Items := MaxArrayItems;
  Budget.Bytes := MaxStringBytes;
end;

procedure Spend(var Remaining: Int64; Amount: Int64);
begin
  if Amount > Remaining then
    raise EPhpArgument.Create('Value exceeds the size limit');
  Dec(Remaining, Amount);
end;

function ZendStringToRaw(Source: PZendString): RawByteString;
begin
  Result := '';
  if Source = nil then
    Exit;
  if Source.Len > MaxStringBytes then
    raise EPhpArgument.Create('String is too long');
  SetLength(Result, Integer(Source.Len));
  if Source.Len > 0 then
    Move(Source.Val, Pointer(Result)^, Source.Len);
end;

function ReadString(Source: PZendString; var Budget: TBudget): RawByteString;
begin
  Result := ZendStringToRaw(Source);
  Spend(Budget.Bytes, Length(Result));
end;

function ArgumentSlot(ExecuteData: PZendExecuteData; Index: Integer): PZval;
begin
  Result := PZval(ExecuteData);
  Inc(Result, CallFrameSlots + Index);
end;

function ReadValue(const Api: TZendApi; Source: PZval; Depth: Integer;
  var Budget: TBudget): TPhpValue; forward;

function ReadArray(const Api: TZendApi; Table: Pointer; Depth: Integer;
  var Budget: TBudget): IPhpArray;
var
  Position: Cardinal;
  Item: PZval;
  StrKey: PZendString;
  IntKey: Int64;
  Value: TPhpValue;
begin
  if Depth > MaxArrayDepth then
    raise EPhpArgument.Create('Array is nested too deeply');
  Result := NewPhpArray;
  Position := 0;
  Api.HashReset(Table, Position);
  Item := Api.HashCurrent(Table, Position);
  while Item <> nil do
  begin
    Spend(Budget.Items, 1);
    Value := ReadValue(Api, Item, Depth, Budget);
    StrKey := nil;
    IntKey := 0;
    if Api.CurrentKey(Table, StrKey, IntKey, Position) = HashKeyIsString then
      Result.PutStr(ReadString(StrKey, Budget), Value)
    else
      Result.PutInt(IntKey, Value);
    Api.HashNext(Table, Position);
    Item := Api.HashCurrent(Table, Position);
  end;
end;

function ReadValue(const Api: TZendApi; Source: PZval; Depth: Integer;
  var Budget: TBudget): TPhpValue;
begin
  if (Source.TypeInfo and ZvalTypeMask) = IS_REFERENCE then
    Source := @PZendReference(Source.Value.Ptr).Val;
  case Source.TypeInfo and ZvalTypeMask of
    IS_NULL: Result := TPhpValue.Null;
    IS_FALSE: Result := TPhpValue.FromBool(False);
    IS_TRUE: Result := TPhpValue.FromBool(True);
    IS_LONG: Result := TPhpValue.FromInt(Source.Value.Lval);
    IS_DOUBLE: Result := TPhpValue.FromFloat(Source.Value.Dval);
    IS_STRING: Result := TPhpValue.FromString(ReadString(Source.Value.Ptr, Budget));
    IS_ARRAY: Result := ArrayValue(
      ReadArray(Api, Source.Value.Ptr, Depth + 1, Budget));
  else
    raise EPhpArgument.Create('Objects and resources are not supported');
  end;
end;

function ZvalToValue(const Api: TZendApi; Source: PZval): TPhpValue;
var
  Budget: TBudget;
begin
  NewBudget(Budget);
  Result := ReadValue(Api, Source, 0, Budget);
end;

procedure UseCallableReader(Reader: TCallableReader);
begin
  GCallableReader := Reader;
end;

procedure ReadArguments(const Api: TZendApi; ExecuteData: PZendExecuteData;
  Signature: TPhpSignature; out Values: TPhpValues; out Present: TPresence);
var
  Declared: Integer;
  Budget: TBudget;
  Slot: PZval;
  I, Count: Integer;
begin
  Declared := Signature.Count;
  Count := Integer(ExecuteData.This.Extra);
  if Count > Declared then
    Count := Declared + 1;
  Values := nil;
  SetLength(Values, Count);
  Present := nil;
  SetLength(Present, Count);
  NewBudget(Budget);
  for I := 0 to Count - 1 do
  begin
    Values[I] := TPhpValue.Null;
    Present[I] := False;
    if I >= Declared then
      Continue;
    Slot := ArgumentSlot(ExecuteData, I);
    Present[I] := (Slot.TypeInfo and ZvalTypeMask) <> IS_UNDEF;
    if not Present[I] then
      Continue;
    if (Signature[I].Kind = ptCallable) and
      ((Slot.TypeInfo and ZvalTypeMask) <> IS_NULL) then
      Values[I] := GCallableReader(Slot)
    else
      Values[I] := ReadValue(Api, Slot, 0, Budget);
  end;
end;

procedure Measure(const Value: TPhpValue; Depth: Integer; var Budget: TBudget);
var
  I: Integer;
  Key: TPhpKey;
  Holder: IZvalHolder;
begin
  { WriteValue runs outside the exception handlers, so reject bad values here }
  if (Value.Kind = pvObject) and
    not (Supports(Value.Ref, IZvalHolder, Holder) and Holder.Alive) then
    raise EPhpExtension.Create('The object cannot be handed back to PHP');
  if Value.Kind = pvCallable then
    raise EPhpExtension.Create('A callable cannot be handed back to PHP');
  if Value.Kind = pvString then
    Spend(Budget.Bytes, Length(Value.Str));
  if (Value.Kind <> pvArray) or (Value.Ref = nil) then
    Exit;
  if Depth >= MaxArrayDepth then
    raise EPhpExtension.Create('Array is nested too deeply');
  Spend(Budget.Items, ArrayOf(Value).Count);
  for I := 0 to ArrayOf(Value).Count - 1 do
  begin
    Key := ArrayOf(Value).Key(I);
    Spend(Budget.Bytes, Length(Key.Str));
    Measure(ArrayOf(Value).Value(I), Depth + 1, Budget);
  end;
end;

procedure ValidateValue(const Value: TPhpValue);
var
  Budget: TBudget;
begin
  NewBudget(Budget);
  Measure(Value, 0, Budget);
end;

procedure WriteString(const Api: TZendApi; Target: PZval; const Value: RawByteString);
var
  Size: NativeUInt;
  Str: PZendString;
  Terminator: PByte;
begin
  { header + bytes + NUL; the length was bounded by the caller }
{$IFDEF FPC}{$HINTS OFF}{$ENDIF} { offsetof idiom }
  if not TryAddSize(NativeUInt(@PZendString(nil).Val), NativeUInt(Length(Value)) + 1, Size) then
{$IFDEF FPC}{$HINTS ON}{$ENDIF}
    Exit;
  Str := Api.Alloc(Size);
  Str.RefCount := 1;
  Str.TypeInfo := ZendStringGcInfo;
  Str.Hash := 0;
  Str.Len := NativeUInt(Length(Value));
{$IFDEF FPC}{$HINTS OFF}{$ENDIF} { pointer arithmetic is intended here }
  Terminator := PByte(Str) + NativeUInt(@PZendString(nil).Val);
{$IFDEF FPC}{$HINTS ON}{$ENDIF}
  if Length(Value) > 0 then
    Move(Pointer(Value)^, Terminator^, Length(Value));
  Inc(Terminator, Length(Value));
  Terminator^ := 0;
  Target.Value.Ptr := Str;
  Target.TypeInfo := ZvalStringRefcounted;
end;

procedure WriteArray(const Api: TZendApi; Target: PZval; const Source: IPhpArray);
var
  I: Integer;
  Key: TPhpKey;
  Item: TZval;
begin
  Target.Value.Ptr := Api.NewArray(Cardinal(Source.Count));
  Target.TypeInfo := ZvalArrayRefcounted;
  for I := 0 to Source.Count - 1 do
  begin
    Key := Source.Key(I);
    Item := Default(TZval);
    WriteValue(Api, @Item, Source.Value(I));
    { the table takes over the reference held by Item }
    if Key.IsString then
      Api.PutString(Target.Value.Ptr, PAnsiChar(Key.Str), Length(Key.Str), @Item)
    else
      Api.PutIndex(Target.Value.Ptr, Key.Int, @Item);
  end;
end;

{ The target gets its own reference to the object. }
procedure WriteObject(Target: PZval; const Value: TPhpValue);
var
  Source: PZval;
begin
  Source := (Value.Ref as IZvalHolder).Source;
  Inc(PCardinal(Source.Value.Ptr)^);
  Target.Value := Source.Value;
  Target.TypeInfo := Source.TypeInfo;
end;

procedure WriteValue(const Api: TZendApi; Target: PZval; const Value: TPhpValue);
begin
  case Value.Kind of
    pvBool:
      if Value.Int <> 0 then
        Target.TypeInfo := IS_TRUE
      else
        Target.TypeInfo := IS_FALSE;
    pvInt:
      begin
        Target.Value.Lval := Value.Int;
        Target.TypeInfo := IS_LONG;
      end;
    pvFloat:
      begin
        Target.Value.Dval := Value.Float;
        Target.TypeInfo := IS_DOUBLE;
      end;
    pvString:
      WriteString(Api, Target, Value.Str);
    pvArray:
      if Value.Ref = nil then
        WriteArray(Api, Target, NewPhpArray)
      else
        WriteArray(Api, Target, ArrayOf(Value));
    pvObject:
      WriteObject(Target, Value);
  else
    Target.TypeInfo := IS_NULL;
  end;
end;

procedure WriteReferences(const Api: TZendApi; ExecuteData: PZendExecuteData;
  const Args: IArgumentList);
var
  I: Integer;
  Value: TPhpValue;
  Slot: PZval;
  Ref: PZendReference;
  Fresh, Old: TZval;
begin
  for I := 0 to Args.Count - 1 do
  begin
    if not Args.TryGetRef(I, Value) then
      Continue;
    Slot := ArgumentSlot(ExecuteData, I);
    if (Slot.TypeInfo and ZvalTypeMask) <> IS_REFERENCE then
      Continue;
    Ref := Slot.Value.Ptr;
    Fresh := Default(TZval);
    WriteValue(Api, @Fresh, Value);
    if Ref.Sources <> nil then
      Api.AssignTypedRef(Ref, @Fresh) { enforces the property type }
    else
    begin
      Old := Ref.Val;
      Ref.Val.Value := Fresh.Value;
      Ref.Val.TypeInfo := Fresh.TypeInfo;
      Api.PtrDtor(@Old); { last: it may run a destructor }
    end;
  end;
end;

end.
