/// The Variables and Constants collections of TPhpScript.
unit PhpExt.Components.Values;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Context;

type
  /// A named scalar. Value is its text; the As properties keep the PHP type.
  TPHPValueItem = class(TCollectionItem)
  private
    FName, FText: string;
    FKind: TPhpScalarKind;
    FModified: Boolean;
    procedure Put(Kind: TPhpScalarKind; const Text: string);
    procedure SetValue(const Value: string);
    function GetAsInteger: Integer;
    procedure SetAsInteger(Value: Integer);
    function GetAsFloat: Double;
    procedure SetAsFloat(Value: Double);
    function GetAsBoolean: Boolean;
    procedure SetAsBoolean(Value: Boolean);
    function IsStored: Boolean;
  protected
    function GetDisplayName: string; override;
  public
    procedure Assign(Source: TPersistent); override;
    /// Numbers and booleans keep their type; Null gives PHP null.
    procedure SetVariant(const Value: Variant);
    /// Used when reading results; does not mark the item as modified.
    procedure Load(Kind: TPhpScalarKind; const Text: RawByteString);
    function Named: TPhpNamed;
    /// True when the application assigned a value.
    property Modified: Boolean read FModified write FModified;
    property AsString: string read FText write SetValue;
    property AsInteger: Integer read GetAsInteger write SetAsInteger;
    property AsFloat: Double read GetAsFloat write SetAsFloat;
    property AsBoolean: Boolean read GetAsBoolean write SetAsBoolean;
  published
    property Name: string read FName write FName;
    property Value: string read FText write SetValue stored IsStored;
  end;

  TPHPVariable = class(TPHPValueItem);
  TPHPConstant = class(TPHPValueItem);

  TPHPVariables = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TPHPVariable;
    procedure SetItem(Index: Integer; Value: TPHPVariable);
  public
    constructor Create(AOwner: TPersistent);
    function Add: TPHPVariable;
    /// Adds "name=value".
    function AddRawString(const Line: string): TPHPVariable;
    /// Case sensitive, like PHP. Returns -1 when unknown.
    function IndexOf(const AName: string): Integer;
    function ByName(const AName: string): TPHPVariable;
    property Items[Index: Integer]: TPHPVariable read GetItem write SetItem; default;
  end;

  TPHPConstants = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TPHPConstant;
    procedure SetItem(Index: Integer; Value: TPHPConstant);
  public
    constructor Create(AOwner: TPersistent);
    function Add: TPHPConstant;
    function IndexOf(const AName: string): Integer;
    function ByName(const AName: string): TPHPConstant;
    property Items[Index: Integer]: TPHPConstant read GetItem write SetItem; default;
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils, System.Variants{$ELSE}SysUtils, Variants{$ENDIF},
  PhpExt.Embed.EmbedError;

function Dot: TFormatSettings;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.DecimalSeparator := '.';
end;

procedure TPHPValueItem.Put(Kind: TPhpScalarKind; const Text: string);
begin
  FKind := Kind;
  FText := Text;
  FModified := True;
end;

procedure TPHPValueItem.SetValue(const Value: string);
begin
  Put(skString, Value);
end;

function TPHPValueItem.IsStored: Boolean;
begin
  Result := FKind <> skUnassigned;
end;

function TPHPValueItem.GetAsInteger: Integer;
begin
  if FText = '' then
    Result := 0
  else if Pos('.', FText) > 0 then
    Result := Trunc(StrToFloat(FText, Dot))
  else
    Result := StrToInt(FText);
end;

procedure TPHPValueItem.SetAsInteger(Value: Integer);
begin
  Put(skInt, IntToStr(Value));
end;

function TPHPValueItem.GetAsFloat: Double;
begin
  if FText = '' then
    Result := 0
  else
    Result := StrToFloat(FText, Dot);
end;

procedure TPHPValueItem.SetAsFloat(Value: Double);
begin
  Put(skFloat, FloatToStr(Value, Dot));
end;

function TPHPValueItem.GetAsBoolean: Boolean;
begin
  Result := (FText <> '') and (FText <> '0') and not SameText(FText, 'false');
end;

procedure TPHPValueItem.SetAsBoolean(Value: Boolean);
begin
  Put(skBool, IntToStr(Ord(Value)));
end;

procedure TPHPValueItem.SetVariant(const Value: Variant);
begin
  case VarType(Value) and varTypeMask of
    varEmpty, varNull: Put(skNull, '');
    varBoolean: AsBoolean := Value;
    varSmallint, varInteger, varShortInt, varByte, varWord, varLongWord, varInt64:
      Put(skInt, IntToStr(Int64(Value)));
    varSingle, varDouble, varCurrency, varDate: AsFloat := Value;
  else
    AsString := VarToStr(Value);
  end;
end;

procedure TPHPValueItem.Load(Kind: TPhpScalarKind; const Text: RawByteString);
begin
  FKind := Kind;
{$IFDEF FPC}
  FText := string(AnsiString(Text)); { UTF-8 }
{$ELSE}
  FText := UTF8ToString(Text);
{$ENDIF}
end;

function TPHPValueItem.Named: TPhpNamed;
begin
  Result.Name := UTF8Encode(FName);
  Result.Kind := FKind;
  Result.Text := UTF8Encode(FText);
end;

procedure TPHPValueItem.Assign(Source: TPersistent);
begin
  if Source is TPHPValueItem then
  begin
    FName := TPHPValueItem(Source).FName;
    FText := TPHPValueItem(Source).FText;
    FKind := TPHPValueItem(Source).FKind;
    FModified := TPHPValueItem(Source).FModified;
  end
  else
    inherited;
end;

function TPHPValueItem.GetDisplayName: string;
begin
  Result := FName;
  if Result = '' then
    Result := inherited GetDisplayName;
end;

function Find(Items: TCollection; const Name: string): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to Items.Count - 1 do
    if TPHPValueItem(Items.Items[I]).Name = Name then
      Exit(I);
end;

constructor TPHPVariables.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TPHPVariable);
end;

function TPHPVariables.Add: TPHPVariable;
begin
  Result := TPHPVariable(inherited Add);
end;

function TPHPVariables.AddRawString(const Line: string): TPHPVariable;
var
  Split: Integer;
begin
  Split := Pos('=', Line);
  if Split < 2 then
    raise EPhpEmbed.Create('Invalid variable: expected name=value');
  Result := Add;
  Result.Name := Copy(Line, 1, Split - 1);
  Result.Value := Copy(Line, Split + 1, MaxInt);
end;

function TPHPVariables.IndexOf(const AName: string): Integer;
begin
  Result := Find(Self, AName);
end;

function TPHPVariables.ByName(const AName: string): TPHPVariable;
var
  I: Integer;
begin
  I := IndexOf(AName);
  if I < 0 then
    Result := nil
  else
    Result := Items[I];
end;

function TPHPVariables.GetItem(Index: Integer): TPHPVariable;
begin
  Result := TPHPVariable(inherited GetItem(Index));
end;

procedure TPHPVariables.SetItem(Index: Integer; Value: TPHPVariable);
begin
  inherited SetItem(Index, Value);
end;

constructor TPHPConstants.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TPHPConstant);
end;

function TPHPConstants.Add: TPHPConstant;
begin
  Result := TPHPConstant(inherited Add);
end;

function TPHPConstants.IndexOf(const AName: string): Integer;
begin
  Result := Find(Self, AName);
end;

function TPHPConstants.ByName(const AName: string): TPHPConstant;
var
  I: Integer;
begin
  I := IndexOf(AName);
  if I < 0 then
    Result := nil
  else
    Result := Items[I];
end;

function TPHPConstants.GetItem(Index: Integer): TPHPConstant;
begin
  Result := TPHPConstant(inherited GetItem(Index));
end;

procedure TPHPConstants.SetItem(Index: Integer; Value: TPHPConstant);
begin
  inherited SetItem(Index, Value);
end;

end.
