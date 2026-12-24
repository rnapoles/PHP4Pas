/// The functions an extension exposes.
unit PhpExt.Core.Registry;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Generics.Collections{$ELSE}Generics.Collections{$ENDIF},
  PhpExt.Core.Types, PhpExt.Core.Signature,
  PhpExt.Core.Callbacks, PhpExt.Core.FunctionDefinition;

type
  TFunctionRegistry = class
  private
    procedure Store(const Name: RawByteString; const Params: array of TPhpParam;
      Returns: TPhpType; Handler: TPhpFunction; Event: TPhpEvent;
      ReturnNullable: Boolean);
  private
    FItems: TObjectList<TFunctionDefinition>;
    function GetItem(Index: Integer): TFunctionDefinition;
    function GetCount: Integer;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(const Name: RawByteString; const Params: array of TPhpParam;
      Returns: TPhpType; Handler: TPhpFunction; ReturnNullable: Boolean = False);
    /// Calls back into an application object.
    procedure AddEvent(const Name: RawByteString; const Params: array of TPhpParam;
      Returns: TPhpType; Event: TPhpEvent; ReturnNullable: Boolean = False);
    /// Case-insensitive, like PHP. Returns nil when unknown.
    function Find(const Name: RawByteString): TFunctionDefinition;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TFunctionDefinition read GetItem; default;
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.ExtensionError;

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
  const Params: array of TPhpParam; Returns: TPhpType; Handler: TPhpFunction;
  ReturnNullable: Boolean);
begin
  if not Assigned(Handler) then
    raise EPhpExtension.Create('Function handler is required');
  Store(Name, Params, Returns, Handler, nil, ReturnNullable);
end;

procedure TFunctionRegistry.AddEvent(const Name: RawByteString;
  const Params: array of TPhpParam; Returns: TPhpType; Event: TPhpEvent;
  ReturnNullable: Boolean);
begin
  if not Assigned(Event) then
    raise EPhpExtension.Create('Function handler is required');
  Store(Name, Params, Returns, nil, Event, ReturnNullable);
end;

procedure TFunctionRegistry.Store(const Name: RawByteString;
  const Params: array of TPhpParam; Returns: TPhpType; Handler: TPhpFunction;
  Event: TPhpEvent; ReturnNullable: Boolean);
var
  Item: TFunctionDefinition;
begin
  if Find(Name) <> nil then
    raise EPhpExtension.Create('Duplicate function name');
  Item := TFunctionDefinition.Create;
  try
    Item.Signature := TPhpSignature.Create(Name, Params, Returns, ReturnNullable);
    Item.Handler := Handler;
    Item.Event := Event;
  except
    Item.Free;
    raise;
  end;
  FItems.Add(Item);
end;

function TFunctionRegistry.Find(const Name: RawByteString): TFunctionDefinition;
var
  Item: TFunctionDefinition;
begin
  Result := nil;
  for Item in FItems do
    if SameText(string(Item.Signature.Name), string(Name)) then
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
