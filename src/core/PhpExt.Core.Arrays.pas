/// IPhpArray implementation: insertion order plus a key index.
unit PhpExt.Core.Arrays;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Types,
  PhpExt.Core.PhpArray;

function NewPhpArray: IPhpArray;

/// True for strings PHP stores as integer keys, such as '7' but not '07'.
function IsIntegerKey(const Key: RawByteString; out Value: Int64): Boolean;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  {$IFNDEF FPC}System.Generics.Collections{$ELSE}Generics.Collections{$ENDIF},
  PhpExt.Core.ExtensionError;

type
  TPhpArray = class(TInterfacedObject, IPhpArray)
  private
    FKeys: array of TPhpKey;
    FValues: array of TPhpValue;
    FCount: Integer;
    FNext: Int64;
    FFull: Boolean; { the highest integer key is taken }
    FIndex: TDictionary<string, Integer>;
    procedure Put(const AKey: TPhpKey; const Item: TPhpValue);
  public
    constructor Create;
    destructor Destroy; override;
    function Count: Integer;
    function Key(Index: Integer): TPhpKey;
    function Value(Index: Integer): TPhpValue;
    procedure Append(const Item: TPhpValue);
    procedure PutInt(AKey: Int64; const Item: TPhpValue);
    procedure PutStr(const AKey: RawByteString; const Item: TPhpValue);
    function TryGet(const AKey: RawByteString; out Item: TPhpValue): Boolean;
  end;

function IsIntegerKey(const Key: RawByteString; out Value: Int64): Boolean;
var
  Text: string;
begin
  Value := 0;
  if (Length(Key) = 0) or (Length(Key) > 20) then
    Exit(False);
  Text := string(Key);
  Result := TryStrToInt64(Text, Value) and (IntToStr(Value) = Text);
end;

{ Maps every byte to one character, so the lookup is binary safe. }
function LookupName(const AKey: TPhpKey): string;
var
  I: Integer;
begin
  if not AKey.IsString then
    Exit('i' + IntToStr(AKey.Int));
  SetLength(Result, Length(AKey.Str) + 1);
  Result[1] := 's';
  for I := 1 to Length(AKey.Str) do
    Result[I + 1] := Char(Byte(AKey.Str[I]));
end;

constructor TPhpArray.Create;
begin
  inherited Create;
  FIndex := TDictionary<string, Integer>.Create;
end;

destructor TPhpArray.Destroy;
begin
  FIndex.Free;
  inherited;
end;

function TPhpArray.Count: Integer;
begin
  Result := FCount;
end;

function TPhpArray.Key(Index: Integer): TPhpKey;
begin
  if (Index < 0) or (Index >= FCount) then
    raise EPhpExtension.Create('Array index out of bounds');
  Result := FKeys[Index];
end;

function TPhpArray.Value(Index: Integer): TPhpValue;
begin
  if (Index < 0) or (Index >= FCount) then
    raise EPhpExtension.Create('Array index out of bounds');
  Result := FValues[Index];
end;

procedure TPhpArray.Put(const AKey: TPhpKey; const Item: TPhpValue);
var
  Name: string;
  Position: Integer;
begin
  Name := LookupName(AKey);
  if FIndex.TryGetValue(Name, Position) then
  begin
    FValues[Position] := Item;
    Exit;
  end;
  if FCount >= MaxArrayItems then
    raise EPhpExtension.Create('Array exceeds the size limit');
  if FCount = Length(FKeys) then
  begin
    SetLength(FKeys, FCount * 2 + 8);
    SetLength(FValues, FCount * 2 + 8);
  end;
  FKeys[FCount] := AKey;
  FValues[FCount] := Item;
  FIndex.Add(Name, FCount);
  Inc(FCount);
  if not AKey.IsString and (AKey.Int >= FNext) then
    if AKey.Int = High(Int64) then
      FFull := True
    else
      FNext := AKey.Int + 1;
end;

procedure TPhpArray.Append(const Item: TPhpValue);
begin
  if FFull then
    raise EPhpExtension.Create('No free integer key');
  PutInt(FNext, Item);
end;

procedure TPhpArray.PutInt(AKey: Int64; const Item: TPhpValue);
var
  NewKey: TPhpKey;
begin
  NewKey.IsString := False;
  NewKey.Int := AKey;
  NewKey.Str := '';
  Put(NewKey, Item);
end;

procedure TPhpArray.PutStr(const AKey: RawByteString; const Item: TPhpValue);
var
  NewKey: TPhpKey;
  Number: Int64;
begin
  if IsIntegerKey(AKey, Number) then
  begin
    PutInt(Number, Item);
    Exit;
  end;
  NewKey.IsString := True;
  NewKey.Int := 0;
  NewKey.Str := AKey;
  Put(NewKey, Item);
end;

function TPhpArray.TryGet(const AKey: RawByteString; out Item: TPhpValue): Boolean;
var
  Wanted: TPhpKey;
  Position: Integer;
begin
  Item := TPhpValue.Null;
  Wanted.IsString := not IsIntegerKey(AKey, Wanted.Int);
  Wanted.Str := AKey;
  Result := FIndex.TryGetValue(LookupName(Wanted), Position);
  if Result then
    Item := FValues[Position];
end;

function NewPhpArray: IPhpArray;
begin
  Result := TPhpArray.Create;
end;

end.
