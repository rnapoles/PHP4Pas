/// The classes and interfaces an extension exposes, in registration order.
unit PhpExt.Core.ClassRegistry;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Generics.Collections{$ELSE}Generics.Collections{$ENDIF},
  PhpExt.Core.Members,
  PhpExt.Core.ClassDefinition;


type
  TClassRegistry = class
  private
    FItems: TObjectList<TClassDefinition>;
    function Store(const Name: RawByteString; Kind: TClassKind): TClassDefinition;
  public
    constructor Create;
    destructor Destroy; override;
    function Add(const Name: RawByteString): TClassDefinition;
    function AddInterface(const Name: RawByteString): TClassDefinition;
    /// Case-insensitive. Nil when unknown.
    function Find(const Name: RawByteString): TClassDefinition;
    function FindByEntry(Entry: Pointer): TClassDefinition;
    property Items: TObjectList<TClassDefinition> read FItems;
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.ExtensionError;

constructor TClassRegistry.Create;
begin
  inherited Create;
  FItems := TObjectList<TClassDefinition>.Create(True);
end;

destructor TClassRegistry.Destroy;
begin
  FItems.Free;
  inherited;
end;

function TClassRegistry.Store(const Name: RawByteString;
  Kind: TClassKind): TClassDefinition;
begin
  if Find(Name) <> nil then
    raise EPhpExtension.Create('Duplicate class name');
  Result := TClassDefinition.Create(Name, Kind);
  FItems.Add(Result);
end;

function TClassRegistry.Add(const Name: RawByteString): TClassDefinition;
begin
  Result := Store(Name, ckClass);
end;

function TClassRegistry.AddInterface(const Name: RawByteString): TClassDefinition;
begin
  Result := Store(Name, ckInterface);
end;

function TClassRegistry.Find(const Name: RawByteString): TClassDefinition;
var
  Item: TClassDefinition;
begin
  Result := nil;
  for Item in FItems do
    if SameText(string(Item.Name), string(Name)) then
      Exit(Item);
end;

function TClassRegistry.FindByEntry(Entry: Pointer): TClassDefinition;
var
  Item: TClassDefinition;
begin
  Result := nil;
  for Item in FItems do
    if Item.Entry = Entry then
      Exit(Item);
end;

end.
