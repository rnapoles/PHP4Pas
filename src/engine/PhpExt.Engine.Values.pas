/// Registers settings, constants and variables with Zend engine functions and
/// reads variables back from the global symbol table. 64-bit, PHP 8.1 - 8.6.
unit PhpExt.Engine.Values;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Engine.Api, PhpExt.Embed.Context;

/// Call inside zend_try, before the script runs. Never raises.
procedure ApplyContext(const Api: TZendApi; SymbolTable: Pointer;
  Context: TPhpRunContext);
/// Call before the request ends. Never raises.
procedure ReadContext(const Api: TZendApi; SymbolTable: Pointer;
  Context: TPhpRunContext);

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Embed.EmbedError;

const
  TypeUndef = 0;
  TypeNull = 1;
  TypeFalse = 2;
  TypeTrue = 3;
  TypeLong = 4;
  TypeDouble = 5;
  TypeString = 6;
  TypeArray = 7;
  TypeObject = 8;
  TypeReference = 10;
  TypeIndirect = 12;
  RefcountedString = TypeString or $100;
  StringGcInfo = TypeString or $10;
  UserConstant = $7FFFFF;     { PHP_USER_CONSTANT; flags 0 ends with the request }
  ModifySystem = 4;           { ZEND_INI_SYSTEM }
  StageRuntime = 16;          { ZEND_INI_STAGE_RUNTIME }

type
  TRawZval = record
    case Integer of
      0: (Lval: Int64; TypeInfo, Extra: Cardinal);
      1: (Dval: Double);
      2: (Ptr: Pointer);
  end;
  PRawZval = ^TRawZval;

  TRawString = record
    RefCount, TypeInfo: Cardinal;
    Hash: UInt64;
    Len: NativeUInt;
    Val: array[0..0] of Byte;
  end;
  PRawString = ^TRawString;

  TRawReference = record
    Gc: UInt64;
    Val: TRawZval;
  end;
  PRawReference = ^TRawReference;

{ request memory: the engine releases it when the request ends }
function NewString(const Api: TZendApi; const Value: RawByteString): PRawString;
begin
  Result := Api.Alloc(32 + NativeUInt(Length(Value)));
  Result.RefCount := 1;
  Result.TypeInfo := StringGcInfo;
  Result.Hash := 0;
  Result.Len := Length(Value);
  if Value <> '' then
    Move(Value[1], Result.Val[0], Length(Value));
  PByte(PByte(@Result.Val[0]) + Length(Value))^ := 0;
end;

function FloatFormat: TFormatSettings;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.DecimalSeparator := '.';
end;

procedure SetConstant(const Api: TZendApi; const Item: TPhpNamed);
var
  Name: PAnsiChar;
  Len: NativeUInt;
begin
  Name := PAnsiChar(Item.Name);
  Len := Length(Item.Name);
  case Item.Kind of
    skInt:
      Api.LongConstant(Name, Len, StrToInt64(string(Item.Text)), 0, UserConstant);
    skFloat:
      Api.DoubleConstant(Name, Len, StrToFloat(string(Item.Text), FloatFormat),
        0, UserConstant);
    skBool:
      if Assigned(Api.BoolConstant) then
        Api.BoolConstant(Name, Len, Item.Text = '1', 0, UserConstant)
      else
        Api.LongConstant(Name, Len, Ord(Item.Text = '1'), 0, UserConstant);
  else
    if (Item.Kind in [skNull, skUnassigned]) and Assigned(Api.NullConstant) then
      Api.NullConstant(Name, Len, 0, UserConstant)
    else
      Api.StringConstant(Name, Len, PAnsiChar(Item.Text), Length(Item.Text), 0,
        UserConstant);
  end;
end;

procedure SetVariable(const Api: TZendApi; Table: Pointer; const Item: TPhpNamed);
var
  Value: TRawZval;
begin
  FillChar(Value, SizeOf(Value), 0);
  case Item.Kind of
    skUnassigned: Exit;
    skNull: Value.TypeInfo := TypeNull;
    skBool:
      if Item.Text = '1' then
        Value.TypeInfo := TypeTrue
      else
        Value.TypeInfo := TypeFalse;
    skInt:
      begin
        Value.Lval := StrToInt64(string(Item.Text));
        Value.TypeInfo := TypeLong;
      end;
    skFloat:
      begin
        Value.Dval := StrToFloat(string(Item.Text), FloatFormat);
        Value.TypeInfo := TypeDouble;
      end;
    skString:
      begin
        Value.Ptr := NewString(Api, Item.Text);
        Value.TypeInfo := RefcountedString;
      end;
  end;
  Api.HashUpdate(Table, PAnsiChar(Item.Name), Length(Item.Name), @Value);
end;

procedure ApplyContext(const Api: TZendApi; SymbolTable: Pointer;
  Context: TPhpRunContext);
var
  I: Integer;
begin
  if Context = nil then
    Exit;
  try
    if (Length(Context.Settings) > 0) and not Assigned(Api.AlterIni) then
      raise EPhpEmbed.Create('The PHP library cannot change settings');
    for I := 0 to High(Context.Settings) do
      with Context.Settings[I] do
        Api.AlterIni(NewString(Api, Name), PAnsiChar(Text), Length(Text),
          ModifySystem, StageRuntime);
    if Context.NativeConstants then
      for I := 0 to High(Context.Constants) do
        SetConstant(Api, Context.Constants[I]);
    if Context.NativeVariables then
      for I := 0 to High(Context.Variables) do
        SetVariable(Api, SymbolTable, Context.Variables[I]);
  except
    on E: Exception do
      Context.Failure := E.Message; { nothing may unwind through zend_try }
  end;
end;

procedure ReadValue(Value: PRawZval; const Name: RawByteString;
  Context: TPhpRunContext);
var
  Str: PRawString;
  Text: RawByteString;
begin
  if Value.TypeInfo and $FF = TypeIndirect then
    Value := Value.Ptr;
  if Value.TypeInfo and $FF = TypeReference then
    Value := @PRawReference(Value.Ptr).Val;
  case Value.TypeInfo and $FF of
    TypeUndef: ;
    TypeNull: AddNamed(Context.Results, Name, skNull, '');
    TypeFalse: AddNamed(Context.Results, Name, skBool, '0');
    TypeTrue: AddNamed(Context.Results, Name, skBool, '1');
    TypeLong:
      AddNamed(Context.Results, Name, skInt,
        RawByteString(AnsiString(IntToStr(Value.Lval))));
    TypeDouble:
      AddNamed(Context.Results, Name, skFloat,
        RawByteString(AnsiString(FloatToStr(Value.Dval, FloatFormat))));
    TypeString:
      begin
        Str := Value.Ptr;
        SetLength(Text, Str.Len);
        if Str.Len > 0 then
          Move(Str.Val[0], Text[1], Str.Len);
        AddNamed(Context.Results, Name, skString, Text);
      end;
    TypeArray: AddNamed(Context.Results, Name, skString, 'Array');
    TypeObject: AddNamed(Context.Results, Name, skString, 'Object');
  end;
end;

procedure ReadContext(const Api: TZendApi; SymbolTable: Pointer;
  Context: TPhpRunContext);
var
  I: Integer;
  Value: PRawZval;
begin
  if (Context = nil) or not Context.NativeVariables then
    Exit;
  try
    for I := 0 to High(Context.Wanted) do
    begin
      Value := Api.HashFind(SymbolTable, PAnsiChar(Context.Wanted[I]),
        Length(Context.Wanted[I]));
      if Value <> nil then
        ReadValue(Value, Context.Wanted[I], Context);
    end;
  except
    on E: Exception do
      Context.Failure := E.Message;
  end;
end;

end.
