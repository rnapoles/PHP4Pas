/// The handles PHP uses for Pascal instances. Main thread only.
unit PhpExt.Components.ObjectTable;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};

type
  { A handle is a registered instance, or a published object property of
    another handle; the latter is resolved on each use and cannot dangle. }
  TPhpObjectTable = class(TComponent)
  private type
    TEntry = record
      Instance: TPersistent; { nil for a property handle, or once freed }
      Parent: Integer;
      Path: string;
    end;
  private
    FEntries: array of TEntry;
    function Put(Instance: TPersistent; Parent: Integer; const Path: string): Integer;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    function Add(Instance: TPersistent): Integer;
    function Child(Parent: Integer; const PropertyName: string): Integer;
    /// Raises when the instance is gone or the handle is unknown.
    function Resolve(Handle: Integer): TPersistent;
    /// Forgets an instance; its handle stops working.
    procedure Release(Handle: Integer);
  end;

function PhpObjects: TPhpObjectTable;

implementation

uses
  {$IFNDEF FPC}System.TypInfo{$ELSE}TypInfo{$ENDIF},
  PhpExt.Embed.EmbedError;

var
  GObjects: TPhpObjectTable = nil;

function PhpObjects: TPhpObjectTable;
begin
  if GObjects = nil then
    GObjects := TPhpObjectTable.Create(nil);
  Result := GObjects;
end;

function TPhpObjectTable.Put(Instance: TPersistent; Parent: Integer;
  const Path: string): Integer;
var
  I: Integer;
begin
  for I := 0 to High(FEntries) do
    if (FEntries[I].Instance = Instance) and (FEntries[I].Parent = Parent) and
       SameText(FEntries[I].Path, Path) then
      Exit(I + 1);
  Result := Length(FEntries) + 1;
  SetLength(FEntries, Result);
  FEntries[Result - 1].Instance := Instance;
  FEntries[Result - 1].Parent := Parent;
  FEntries[Result - 1].Path := Path;
end;

function TPhpObjectTable.Add(Instance: TPersistent): Integer;
begin
  Result := Put(Instance, 0, '');
  if Instance is TComponent then
    TComponent(Instance).FreeNotification(Self);
end;

function TPhpObjectTable.Child(Parent: Integer; const PropertyName: string): Integer;
begin
  Result := Put(nil, Parent, PropertyName);
end;

function TPhpObjectTable.Resolve(Handle: Integer): TPersistent;
var
  Value: TObject;
begin
  Result := nil;
  if (Handle > 0) and (Handle <= Length(FEntries)) then
    with FEntries[Handle - 1] do
      if Parent = 0 then
        Result := Instance
      else
      begin
        Value := GetObjectProp(Resolve(Parent), Path);
        if Value is TPersistent then
          Result := TPersistent(Value);
      end;
  if Result = nil then
    raise EPhpEmbed.Create('The object no longer exists');
end;

procedure TPhpObjectTable.Release(Handle: Integer);
begin
  if (Handle > 0) and (Handle <= Length(FEntries)) then
    FEntries[Handle - 1].Instance := nil;
end;

procedure TPhpObjectTable.Notification(AComponent: TComponent;
  Operation: TOperation);
var
  I: Integer;
begin
  inherited;
  if Operation = opRemove then
    for I := 0 to High(FEntries) do
      if FEntries[I].Instance = AComponent then
        FEntries[I].Instance := nil;
end;

initialization

finalization
  GObjects.Free;

end.
