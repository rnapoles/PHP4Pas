/// Registers settings, constants and variables with Zend engine functions and
/// reads variables back from the global symbol table. 64-bit, PHP 8.0 - 8.6.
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
  PhpExt.Core.Types, PhpExt.Zend.Abi, PhpExt.Zend.Marshal,
  PhpExt.Embed.EmbedError;

{ request memory: the engine releases it when the request ends }
function NewZval(const Api: TZendApi; const Value: TPhpValue): TZval;
begin
  FillChar(Result, SizeOf(Result), 0);
  WriteValue(Api.Zend, @Result, Value);
end;

procedure SetConstant(const Api: TZendApi; const Item: TPhpNamed);
var
  Name: PAnsiChar;
  Len: NativeUInt;
  Value: TPhpValue;
begin
  Name := PAnsiChar(Item.Name);
  Len := Length(Item.Name);
  Value := Item.Value;
  case Value.Kind of
    pvInt:
      Api.Config.LongConstant(Name, Len, Value.Int, 0, PhpUserConstant);
    pvFloat:
      Api.Config.DoubleConstant(Name, Len, Value.Float, 0, PhpUserConstant);
    pvBool:
      if Assigned(Api.Config.BoolConstant) then
        Api.Config.BoolConstant(Name, Len, Value.Int <> 0, 0, PhpUserConstant)
      else
        Api.Config.LongConstant(Name, Len, Value.Int, 0, PhpUserConstant);
  else
    if (Value.Kind = pvNull) and Assigned(Api.NullConstant) then
      Api.NullConstant(Name, Len, 0, PhpUserConstant)
    else
      Api.Config.StringConstant(Name, Len, PAnsiChar(Value.Str),
        Length(Value.Str), 0, PhpUserConstant);
  end;
end;

procedure SetVariable(const Api: TZendApi; Table: Pointer; const Item: TPhpNamed);
var
  Value: TZval;
begin
  if not Item.Assigned then
    Exit;
  Value := NewZval(Api, Item.Value);
  Api.Zend.PutString(Table, PAnsiChar(Item.Name), Length(Item.Name), @Value);
end;

procedure SetIni(const Api: TZendApi; const Item: TPhpNamed);
var
  Name: TZval;
begin
  Name := NewZval(Api, TPhpValue.FromString(Item.Name));
  Api.AlterIni(Name.Value.Ptr, PAnsiChar(Item.Value.Str), Length(Item.Value.Str),
    ZendIniSystem, ZendIniStageRuntime);
  Api.PtrDtor(@Name); { the engine does not take over the name }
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
      SetIni(Api, Context.Settings[I]);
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

procedure ReadValue(Source: PZval; const Name: RawByteString;
  Context: TPhpRunContext);

  procedure Keep(const Value: TPhpValue);
  begin
    AddNamed(Context.Results, Name, Value);
  end;

begin
  if Source.TypeInfo and ZvalTypeMask = IS_INDIRECT then
    Source := Source.Value.Ptr;
  if Source.TypeInfo and ZvalTypeMask = IS_REFERENCE then
    Source := @PZendReference(Source.Value.Ptr).Val;
  case Source.TypeInfo and ZvalTypeMask of
    IS_NULL: Keep(TPhpValue.Null);
    IS_FALSE: Keep(TPhpValue.FromBool(False));
    IS_TRUE: Keep(TPhpValue.FromBool(True));
    IS_LONG: Keep(TPhpValue.FromInt(Source.Value.Lval));
    IS_DOUBLE: Keep(TPhpValue.FromFloat(Source.Value.Dval));
    IS_STRING: Keep(TPhpValue.FromString(ZendStringToRaw(Source.Value.Ptr)));
    IS_ARRAY: Keep(TPhpValue.FromString('Array'));
    IS_OBJECT: Keep(TPhpValue.FromString('Object'));
  end;
end;

procedure ReadContext(const Api: TZendApi; SymbolTable: Pointer;
  Context: TPhpRunContext);
var
  I: Integer;
  Value: PZval;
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
