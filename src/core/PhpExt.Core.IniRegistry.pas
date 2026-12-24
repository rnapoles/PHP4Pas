/// INI settings an extension declares.
unit PhpExt.Core.IniRegistry;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Generics.Collections{$ELSE}Generics.Collections{$ENDIF};

type
  { iaAnywhere: also ini_set(); iaSystem: only php.ini or the command line }
  TIniAccess = (iaAnywhere, iaSystem);

  TIniDefinition = record
    Name, DefaultValue: RawByteString;
    Access: TIniAccess;
  end;

  TIniRegistry = class
  private
    FPrefix: RawByteString;
    FItems: TList<TIniDefinition>;
    function GetCount: Integer;
    function GetItem(Index: Integer): TIniDefinition;
  public
    /// Every setting name must start with "<ModuleName>.".
    constructor Create(const ModuleName: RawByteString);
    destructor Destroy; override;
    procedure Add(const Name, DefaultValue: RawByteString; Access: TIniAccess);
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TIniDefinition read GetItem; default;
  end;

implementation

uses
  PhpExt.Core.Types,
  PhpExt.Core.ExtensionError;

constructor TIniRegistry.Create(const ModuleName: RawByteString);
begin
  inherited Create;
  FPrefix := ModuleName + '.';
  FItems := TList<TIniDefinition>.Create;
end;

destructor TIniRegistry.Destroy;
begin
  FItems.Free;
  inherited;
end;

procedure TIniRegistry.Add(const Name, DefaultValue: RawByteString; Access: TIniAccess);
var
  Item: TIniDefinition;
  I: Integer;
begin
  if (Length(Name) <= Length(FPrefix)) or (Length(Name) > 128) or
     (Copy(Name, 1, Length(FPrefix)) <> FPrefix) then
    raise EPhpExtension.Create('A setting name must start with the module name');
  for I := 1 to Length(Name) do
    if not (Name[I] in ['a'..'z', '0'..'9', '_', '.']) then
      raise EPhpExtension.Create('Invalid setting name');
  if Pos(RawByteString(#0), DefaultValue) > 0 then
    raise EPhpExtension.Create('A setting value cannot contain NUL');
  for Item in FItems do
    if Item.Name = Name then
      raise EPhpExtension.Create('Duplicate setting name');
  Item.Name := Name;
  Item.DefaultValue := DefaultValue;
  Item.Access := Access;
  FItems.Add(Item);
end;

function TIniRegistry.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TIniRegistry.GetItem(Index: Integer): TIniDefinition;
begin
  Result := FItems[Index];
end;

end.
