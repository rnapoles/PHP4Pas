/// A collection of named values.
unit PhpExt.Components.ValueItems;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF};

type
  TPHPValueItems = class(TOwnedCollection)
  public
    /// Case sensitive, like PHP. Returns -1 when unknown.
    function IndexOf(const AName: string): Integer;
  end;

implementation

uses
  PhpExt.Components.ValueItem;

function TPHPValueItems.IndexOf(const AName: string): Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to Count - 1 do
    if TPHPValueItem(inherited GetItem(I)).Name = AName then
      Exit(I);
end;

end.
