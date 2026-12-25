/// The libraries a script uses.
unit PhpExt.Components.LibraryRefs;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.PhpLibrary, PhpExt.Components.LibraryRef;

type
  TPhpLibraryAssigned = procedure(Value: TPHPLibrary) of object;

  TPhpLibraryRefs = class(TOwnedCollection)
  private
    FOnAssigned: TPhpLibraryAssigned;
    function GetItem(Index: Integer): TPhpLibraryRef;
  public
    constructor Create(AOwner: TPersistent; OnAssigned: TPhpLibraryAssigned);
    function Add: TPhpLibraryRef;
    procedure Assigned(Value: TPHPLibrary);
    property Items[Index: Integer]: TPhpLibraryRef read GetItem; default;
  end;

implementation

constructor TPhpLibraryRefs.Create(AOwner: TPersistent;
  OnAssigned: TPhpLibraryAssigned);
begin
  inherited Create(AOwner, TPhpLibraryRef);
  FOnAssigned := OnAssigned;
end;

function TPhpLibraryRefs.Add: TPhpLibraryRef;
begin
  Result := TPhpLibraryRef(inherited Add);
end;

procedure TPhpLibraryRefs.Assigned(Value: TPHPLibrary);
begin
  FOnAssigned(Value);
end;

function TPhpLibraryRefs.GetItem(Index: Integer): TPhpLibraryRef;
begin
  Result := TPhpLibraryRef(inherited GetItem(Index));
end;

end.
