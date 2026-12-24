/// Global constants an extension defines.
unit PhpExt.Core.Constants;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Generics.Collections{$ELSE}Generics.Collections{$ENDIF},
  PhpExt.Core.Types;

type
  TConstantDefinition = record
    Name: RawByteString;
    Value: TPhpValue;
  end;

  TConstantRegistry = class
  private
    FItems: TList<TConstantDefinition>;
    function GetCount: Integer;
    function GetItem(Index: Integer): TConstantDefinition;
  public
    constructor Create;
    destructor Destroy; override;
    /// Value must be a bool, int, float or string. Names are case-sensitive.
    procedure Add(const Name: RawByteString; const Value: TPhpValue);
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TConstantDefinition read GetItem; default;
  end;

implementation

uses
  PhpExt.Core.Signature,
  PhpExt.Core.ExtensionError;

constructor TConstantRegistry.Create;
begin
  inherited Create;
  FItems := TList<TConstantDefinition>.Create;
end;

destructor TConstantRegistry.Destroy;
begin
  FItems.Free;
  inherited;
end;

procedure TConstantRegistry.Add(const Name: RawByteString; const Value: TPhpValue);
var
  Item: TConstantDefinition;
begin
  if not IsValidPhpIdentifier(Name) then
    raise EPhpExtension.Create('Invalid constant name');
  if not (Value.Kind in [pvBool, pvInt, pvFloat, pvString]) then
    raise EPhpExtension.Create('A constant must be a scalar value');
  for Item in FItems do
    if Item.Name = Name then
      raise EPhpExtension.Create('Duplicate constant name');
  Item.Name := Name;
  Item.Value := Value;
  FItems.Add(Item);
end;

function TConstantRegistry.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TConstantRegistry.GetItem(Index: Integer): TConstantDefinition;
begin
  Result := FItems[Index];
end;

end.
