/// A named, typed scalar.
unit PhpExt.Components.ValueItem;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Core.Types, PhpExt.Embed.Context;

type
  /// A named scalar. Value is its text; the As properties keep the PHP type.
  TPHPValueItem = class(TCollectionItem)
  private
    FName: string;
    FValue: TPhpValue;
    FAssigned, FModified: Boolean;
    procedure Put(const Value: TPhpValue);
    function GetText: string;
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
    procedure Load(const Value: TPhpValue);
    function Named: TPhpNamed;
    /// True when the application assigned a value.
    property Modified: Boolean read FModified write FModified;
    property AsString: string read GetText write SetValue;
    property AsInteger: Integer read GetAsInteger write SetAsInteger;
    property AsFloat: Double read GetAsFloat write SetAsFloat;
    property AsBoolean: Boolean read GetAsBoolean write SetAsBoolean;
  published
    property Name: string read FName write FName;
    property Value: string read GetText write SetValue stored IsStored;
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils, System.Variants{$ELSE}SysUtils, Variants{$ENDIF},
  PhpExt.Embed.ScalarText, PhpExt.Components.VariantValues;

procedure TPHPValueItem.Put(const Value: TPhpValue);
begin
  Load(Value);
  FModified := True;
end;

procedure TPHPValueItem.Load(const Value: TPhpValue);
begin
  FValue := Value;
  FAssigned := True;
end;

function TPHPValueItem.GetText: string;
begin
  if not FAssigned then
    Exit('');
{$IFDEF FPC}
  Result := string(AnsiString(ScalarToText(FValue))); { UTF-8 }
{$ELSE}
  Result := UTF8ToString(ScalarToText(FValue));
{$ENDIF}
end;

procedure TPHPValueItem.SetValue(const Value: string);
begin
  Put(TPhpValue.FromString(UTF8Encode(Value)));
end;

function TPHPValueItem.IsStored: Boolean;
begin
  Result := FAssigned;
end;

function TPHPValueItem.GetAsInteger: Integer;
begin
  if FAssigned and (FValue.Kind = pvFloat) then
    Result := Trunc(FValue.Float)
  else if GetText = '' then
    Result := 0
  else
    Result := StrToInt(GetText);
end;

procedure TPHPValueItem.SetAsInteger(Value: Integer);
begin
  Put(TPhpValue.FromInt(Value));
end;

function TPHPValueItem.GetAsFloat: Double;
var
  Parsed: TPhpValue;
begin
  if not FAssigned or (GetText = '') then
    Exit(0);
  if FValue.Kind = pvFloat then
    Exit(FValue.Float);
  Parsed := TextToScalar(pvFloat, ScalarToText(FValue));
  if Parsed.Kind <> pvFloat then
    raise EConvertError.CreateFmt('%s is not a number', [GetText]);
  Result := Parsed.Float;
end;

procedure TPHPValueItem.SetAsFloat(Value: Double);
begin
  Put(TPhpValue.FromFloat(Value));
end;

function TPHPValueItem.GetAsBoolean: Boolean;
var
  Text: string;
begin
  Text := GetText;
  Result := (Text <> '') and (Text <> '0') and not SameText(Text, 'false');
end;

procedure TPHPValueItem.SetAsBoolean(Value: Boolean);
begin
  Put(TPhpValue.FromBool(Value));
end;

procedure TPHPValueItem.SetVariant(const Value: Variant);
begin
  Put(FromVariant(Value));
end;

function TPHPValueItem.Named: TPhpNamed;
begin
  Result.Name := UTF8Encode(FName);
  Result.Assigned := FAssigned;
  Result.Value := FValue;
end;

procedure TPHPValueItem.Assign(Source: TPersistent);
begin
  if Source is TPHPValueItem then
  begin
    FName := TPHPValueItem(Source).FName;
    FValue := TPHPValueItem(Source).FValue;
    FAssigned := TPHPValueItem(Source).FAssigned;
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

end.
