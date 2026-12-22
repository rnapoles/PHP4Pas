/// Declares the functions an extension exposes and validates the declarations.
unit PhpExt.Core.Registry;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  {$IFNDEF FPC}System.Generics.Collections{$ELSE}Generics.Collections{$ENDIF},
  PhpExt.Core.Types;

type
  TFunctionDefinition = class
  public
    Name: RawByteString;
    Params: TArray<RawByteString>;
    Handler: TPhpFunction;
  end;

  TFunctionRegistry = class
  private
    FItems: TObjectList<TFunctionDefinition>;
    function GetItem(Index: Integer): TFunctionDefinition;
    function GetCount: Integer;
  public
    constructor Create;
    destructor Destroy; override;
    /// All declared parameters are required.
    procedure Add(const Name: RawByteString; const Params: array of RawByteString;
      Handler: TPhpFunction);
    /// Case-insensitive, like PHP. Returns nil when unknown.
    function Find(const Name: RawByteString): TFunctionDefinition;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TFunctionDefinition read GetItem; default;
  end;

function IsValidPhpIdentifier(const Name: RawByteString): Boolean;

implementation

function IsValidPhpIdentifier(const Name: RawByteString): Boolean;
var
  I: Integer;
begin
  Result := (Length(Name) > 0) and (Length(Name) <= 64) and
    not (Name[1] in ['0'..'9']);
  for I := 1 to Length(Name) do
    Result := Result and (Name[I] in ['a'..'z', 'A'..'Z', '0'..'9', '_']);
end;

constructor TFunctionRegistry.Create;
begin
  inherited Create;
  FItems := TObjectList<TFunctionDefinition>.Create(True);
end;

destructor TFunctionRegistry.Destroy;
begin
  FItems.Free;
  inherited;
end;

procedure TFunctionRegistry.Add(const Name: RawByteString;
  const Params: array of RawByteString; Handler: TPhpFunction);
var
  Item: TFunctionDefinition;
  I: Integer;
begin
  if not IsValidPhpIdentifier(Name) then
    raise EPhpExtension.Create('Invalid function name');
  if Find(Name) <> nil then
    raise EPhpExtension.Create('Duplicate function name');
  if not Assigned(Handler) then
    raise EPhpExtension.Create('Function handler is required');
  for I := 0 to High(Params) do
    if not IsValidPhpIdentifier(Params[I]) then
      raise EPhpExtension.Create('Invalid parameter name');
  Item := TFunctionDefinition.Create;
  Item.Name := Name;
  Item.Handler := Handler;
  SetLength(Item.Params, Length(Params));
  for I := 0 to High(Params) do
    Item.Params[I] := Params[I];
  FItems.Add(Item);
end;

function TFunctionRegistry.Find(const Name: RawByteString): TFunctionDefinition;
var
  Item: TFunctionDefinition;
begin
  Result := nil;
  for Item in FItems do
    if SameText(string(Item.Name), string(Name)) then
      Exit(Item);
end;

function TFunctionRegistry.GetItem(Index: Integer): TFunctionDefinition;
begin
  Result := FItems[Index];
end;

function TFunctionRegistry.GetCount: Integer;
begin
  Result := FItems.Count;
end;

end.
