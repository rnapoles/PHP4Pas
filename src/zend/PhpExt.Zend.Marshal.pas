/// Converts between zvals and engine-independent Pascal values.
unit PhpExt.Zend.Marshal;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Types, PhpExt.Zend.Abi, PhpExt.Zend.Api;

/// Strict: no type juggling. Index is zero based.
function CreateArgumentList(const Api: TZendApi;
  ExecuteData: PZendExecuteData): IArgumentList;

procedure WriteValue(const Api: TZendApi; Target: PZval; const Value: TPhpValue);

function ZendStringToRaw(Source: PZendString): RawByteString;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.SafeMath, PhpExt.Core.DynamicArray;

const
  { sizeof(zend_execute_data) rounded up to whole zval slots }
  CallFrameSlots = (SizeOf(TZendExecuteData) + SizeOf(TZval) - 1) div SizeOf(TZval);

type
  TArgumentList = class(TInterfacedObject, IArgumentList)
  private
    FApi: TZendApi;
    FData: PZendExecuteData;
    function Fetch(Index: Integer; Expected: Cardinal; const TypeName: string): PZval;
  public
    constructor Create(const Api: TZendApi; Data: PZendExecuteData);
    function Count: Integer;
    function AsInt(Index: Integer): Int64;
    function AsString(Index: Integer): RawByteString;
    function AsIntArray(Index: Integer): TInt64Array;
  end;

function Deref(Value: PZval): PZval;
begin
  Result := Value;
  if (Result.TypeInfo and ZvalTypeMask) = IS_REFERENCE then
    Result := @PZendReference(Result.Value.Ptr).Val;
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

constructor TArgumentList.Create(const Api: TZendApi; Data: PZendExecuteData);
begin
  inherited Create;
  FApi := Api;
  FData := Data;
end;

function TArgumentList.Count: Integer;
begin
  Result := Integer(FData.This.Extra);
end;

function TArgumentList.Fetch(Index: Integer; Expected: Cardinal;
  const TypeName: string): PZval;
begin
  if (Index < 0) or (Index >= Count) then
    raise EPhpArgument.CreateFmt('Argument #%d is missing', [Index + 1]);
  Result := PZval(FData);
  Inc(Result, CallFrameSlots + Index);
  Result := Deref(Result);
  if (Result.TypeInfo and ZvalTypeMask) <> Expected then
    raise EPhpArgument.CreateFmt('Argument #%d must be of type %s',
      [Index + 1, TypeName]);
end;

function TArgumentList.AsInt(Index: Integer): Int64;
begin
  Result := Fetch(Index, IS_LONG, 'int').Value.Lval;
end;

function TArgumentList.AsString(Index: Integer): RawByteString;
begin
  Result := ZendStringToRaw(Fetch(Index, IS_STRING, 'string').Value.Ptr);
end;

function TArgumentList.AsIntArray(Index: Integer): TInt64Array;
var
  Table: Pointer;
  Position: Cardinal;
  Item: PZval;
  List: TSafeArray<Int64>;
  I: Integer;
begin
  Table := Fetch(Index, IS_ARRAY, 'array').Value.Ptr;
  Result := nil;
  List.Init(MaxArrayItems);
  Position := 0;
  FApi.HashReset(Table, Position);
  Item := FApi.HashCurrent(Table, Position);
  while Item <> nil do
  begin
    Item := Deref(Item);
    if (Item.TypeInfo and ZvalTypeMask) <> IS_LONG then
      raise EPhpArgument.CreateFmt('Argument #%d must contain only int',
        [Index + 1]);
    List.Push(Item.Value.Lval);
    FApi.HashNext(Table, Position);
    Item := FApi.HashCurrent(Table, Position);
  end;
  SetLength(Result, List.Count);
  for I := 0 to List.Count - 1 do
    Result[I] := List.Get(I);
end;

function CreateArgumentList(const Api: TZendApi;
  ExecuteData: PZendExecuteData): IArgumentList;
begin
  Result := TArgumentList.Create(Api, ExecuteData);
end;

procedure WriteString(const Api: TZendApi; Target: PZval; const Value: RawByteString);
var
  Size: NativeUInt;
  Str: PZendString;
  Terminator: PByte;
begin
  { header + bytes + NUL; the length was bounded by the caller }
  if not TryAddSize(NativeUInt(@PZendString(nil).Val), NativeUInt(Length(Value)) + 1, Size) then
    Exit;
  Str := Api.Alloc(Size);
  Str.RefCount := 1;
  Str.TypeInfo := ZendStringGcInfo;
  Str.Hash := 0;
  Str.Len := NativeUInt(Length(Value));
  Terminator := PByte(Str) + NativeUInt(@PZendString(nil).Val);
  if Length(Value) > 0 then
    Move(Pointer(Value)^, Terminator^, Length(Value));
  Inc(Terminator, Length(Value));
  Terminator^ := 0;
  Target.Value.Ptr := Str;
  Target.TypeInfo := ZvalStringRefcounted;
end;

procedure WriteValue(const Api: TZendApi; Target: PZval; const Value: TPhpValue);
var
  I: Integer;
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
    pvString:
      WriteString(Api, Target, Value.Str);
    pvIntArray:
      begin
        Target.Value.Ptr := Api.NewArray(Cardinal(Length(Value.Items)));
        Target.TypeInfo := ZvalArrayRefcounted;
        for I := 0 to High(Value.Items) do
          Api.ArrayAddLong(Target, Value.Items[I]);
      end;
  else
    Target.TypeInfo := IS_NULL;
  end;
end;

end.
