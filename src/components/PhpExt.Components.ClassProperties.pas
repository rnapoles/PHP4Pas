/// The properties of a TPHPClass.
unit PhpExt.Components.ClassProperties;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.ValueItems, PhpExt.Components.ClassProperty;

type
  TClassProperties = class(TPHPValueItems)
  private
    function GetItem(Index: Integer): TClassProperty;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TClassProperty;
    /// Case sensitive, like PHP. Nil when unknown.
    function ByName(const AName: string): TClassProperty;
    property Items[Index: Integer]: TClassProperty read GetItem; default;
  end;

implementation

constructor TClassProperties.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TClassProperty);
end;

function TClassProperties.Add: TClassProperty;
begin
  Result := TClassProperty(inherited Add);
end;

function TClassProperties.ByName(const AName: string): TClassProperty;
var
  I: Integer;
begin
  I := IndexOf(AName);
  if I < 0 then
    Result := nil
  else
    Result := Items[I];
end;

function TClassProperties.GetItem(Index: Integer): TClassProperty;
begin
  Result := TClassProperty(inherited GetItem(Index));
end;

end.
