/// The php.ini settings of a module.
unit PhpExt.Components.PHPIniEntries;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.PHPIniEntry;

type
  TPHPIniEntries = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TPHPIniEntry;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TPHPIniEntry;
    /// Nil when unknown.
    function ByName(const AName: string): TPHPIniEntry;
    property Items[Index: Integer]: TPHPIniEntry read GetItem; default;
  end;

implementation

constructor TPHPIniEntries.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TPHPIniEntry);
end;

function TPHPIniEntries.Add: TPHPIniEntry;
begin
  Result := TPHPIniEntry(inherited Add);
end;

function TPHPIniEntries.ByName(const AName: string): TPHPIniEntry;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    if Items[I].Name = AName then
      Exit(Items[I]);
  Result := nil;
end;

function TPHPIniEntries.GetItem(Index: Integer): TPHPIniEntry;
begin
  Result := TPHPIniEntry(inherited GetItem(Index));
end;

end.
