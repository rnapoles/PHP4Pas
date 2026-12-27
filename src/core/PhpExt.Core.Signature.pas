/// Declared parameter and return types of a function or method.
unit PhpExt.Core.Signature;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Types;

type
  { ptNone: no declared type (constructors). ptVoid: return type only. }
  TPhpType = (ptNone, ptMixed, ptBool, ptInt, ptFloat, ptString, ptArray, ptVoid, ptCallable);

  TPhpParam = record
    Name: RawByteString;
    Kind: TPhpType;
    Nullable, Optional, ByRef: Boolean;
    Default: TPhpValue;
    function AsNullable: TPhpParam;
    function AsByRef: TPhpParam;
    function WithDefault(const Value: TPhpValue): TPhpParam;
  end;

  TPhpSignature = class
  private
    FName: RawByteString;
    FParams: array of TPhpParam;
    FReturns: TPhpType;
    FReturnNullable: Boolean;
    FRequired: Integer;
    FTypeErrors: Boolean;
    function GetParam(Index: Integer): TPhpParam;
    function GetCount: Integer;
  public
    constructor Create(const AName: RawByteString; const AParams: array of TPhpParam;
      AReturns: TPhpType; AReturnNullable: Boolean = False);
    property Name: RawByteString read FName;
    property Count: Integer read GetCount;
    property Required: Integer read FRequired;
    property Params[Index: Integer]: TPhpParam read GetParam; default;
    /// Mismatches raise TypeError instead of InvalidArgumentException.
    property TypeErrors: Boolean read FTypeErrors write FTypeErrors;
    property Returns: TPhpType read FReturns;
    property ReturnNullable: Boolean read FReturnNullable;
  end;

function Param(const Name: RawByteString; Kind: TPhpType): TPhpParam;
function IsValidPhpIdentifier(const Name: RawByteString): Boolean;
function TypeName(Kind: TPhpType): string;
/// True when Value satisfies the declared type. An int satisfies float.
function Accepts(Kind: TPhpType; Nullable: Boolean; const Value: TPhpValue): Boolean;
/// PHP source for a default value, used by reflection and named arguments.
function DefaultLiteral(const Value: TPhpValue): RawByteString;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  {$IFNDEF FPC}System.Math{$ELSE}Math{$ENDIF},
  PhpExt.Core.ExtensionError, PhpExt.Core.PhpArray;

function IsValidPhpIdentifier(const Name: RawByteString): Boolean;
var
  I: Integer;
begin
  Result := (Length(Name) > 0) and (Length(Name) <= 64) and
    not (Name[1] in ['0'..'9']);
  for I := 1 to Length(Name) do
    Result := Result and (Name[I] in ['a'..'z', 'A'..'Z', '0'..'9', '_']);
end;

function Param(const Name: RawByteString; Kind: TPhpType): TPhpParam;
begin
  Result.Name := Name;
  Result.Kind := Kind;
  Result.Nullable := False;
  Result.Optional := False;
  Result.ByRef := False;
  Result.Default := TPhpValue.Null;
end;

function TPhpParam.AsNullable: TPhpParam;
begin
  Result := Self;
  Result.Nullable := True;
end;

function TPhpParam.AsByRef: TPhpParam;
begin
  Result := Self;
  Result.ByRef := True;
end;

function TPhpParam.WithDefault(const Value: TPhpValue): TPhpParam;
begin
  Result := Self;
  Result.Optional := True;
  Result.Default := Value;
  if Value.Kind = pvNull then
    Result.Nullable := True;
end;

function TypeName(Kind: TPhpType): string;
const
  Names: array[TPhpType] of string =
    ('', 'mixed', 'bool', 'int', 'float', 'string', 'array', 'void', 'callable');
begin
  Result := Names[Kind];
end;

function Accepts(Kind: TPhpType; Nullable: Boolean; const Value: TPhpValue): Boolean;
begin
  if Value.Kind = pvNull then
    Exit(Nullable or (Kind in [ptNone, ptMixed, ptVoid]));
  case Kind of
    ptNone, ptMixed: Result := True;
    ptBool: Result := Value.Kind = pvBool;
    ptInt: Result := Value.Kind = pvInt;
    ptFloat: Result := Value.Kind in [pvInt, pvFloat];
    ptString: Result := Value.Kind = pvString;
    ptArray: Result := Value.Kind = pvArray;
    ptCallable: Result := Value.Kind = pvCallable;
  else
    Result := False;
  end;
end;

function DefaultLiteral(const Value: TPhpValue): RawByteString;
var
  Format: TFormatSettings;
  I: Integer;
begin
  case Value.Kind of
    pvNull: Result := 'null';
    pvBool:
      if Value.Int <> 0 then
        Result := 'true'
      else
        Result := 'false';
    pvInt:
      if Value.Int = Low(Int64) then
        Result := 'PHP_INT_MIN' { the digits alone would parse as a float }
      else
        Result := RawByteString(AnsiString(IntToStr(Value.Int)));
    pvFloat:
      begin
        if IsNan(Value.Float) or IsInfinite(Value.Float) then
          raise EPhpExtension.Create('A float default must be finite');
        FillChar(Format, SizeOf(Format), 0);
        Format.DecimalSeparator := '.';
        Result := RawByteString(AnsiString(FloatToStrF(Value.Float, ffExponent, 17, 1, Format)));
      end;
    pvString:
      begin
        Result := '''';
        for I := 1 to Length(Value.Str) do
        begin
          if Value.Str[I] = #0 then
            raise EPhpExtension.Create('A string default cannot contain NUL');
          if Value.Str[I] in ['''', '\'] then
            Result := Result + '\';
          Result := Result + Copy(Value.Str, I, 1);
        end;
        Result := Result + '''';
      end;
  else
    if Value.Kind <> pvArray then
      raise EPhpExtension.Create('This value cannot be a default');
    if (Value.Ref <> nil) and (ArrayOf(Value).Count > 0) then
      raise EPhpExtension.Create('Only an empty array can be a default');
    Result := '[]';
  end;
end;

constructor TPhpSignature.Create(const AName: RawByteString;
  const AParams: array of TPhpParam; AReturns: TPhpType; AReturnNullable: Boolean);
var
  I, J: Integer;
  Item: TPhpParam;
begin
  inherited Create;
  if not IsValidPhpIdentifier(AName) then
    raise EPhpExtension.Create('Invalid function name');
  if AReturnNullable and (AReturns in [ptNone, ptVoid, ptMixed]) then
    raise EPhpExtension.Create('This return type cannot be nullable');
  FName := AName;
  FReturns := AReturns;
  FReturnNullable := AReturnNullable;
  SetLength(FParams, Length(AParams));
  for I := 0 to High(AParams) do
  begin
    Item := AParams[I];
    if not IsValidPhpIdentifier(Item.Name) then
      raise EPhpExtension.Create('Invalid parameter name');
    for J := 0 to I - 1 do
      if FParams[J].Name = Item.Name then
        raise EPhpExtension.Create('Duplicate parameter name');
    if Item.Kind in [ptNone, ptVoid] then
      raise EPhpExtension.Create('Invalid parameter type');
    if Item.Optional then
    begin
      if not Accepts(Item.Kind, Item.Nullable, Item.Default) then
        raise EPhpExtension.Create('Default does not match the parameter type');
      DefaultLiteral(Item.Default); { reject unsupported defaults early }
    end
    else
    begin
      if FRequired < I then
        raise EPhpExtension.Create('A required parameter follows an optional one');
      FRequired := I + 1;
    end;
    FParams[I] := Item;
  end;
end;

function TPhpSignature.GetParam(Index: Integer): TPhpParam;
begin
  Result := FParams[Index];
end;

function TPhpSignature.GetCount: Integer;
begin
  Result := Length(FParams);
end;

end.
