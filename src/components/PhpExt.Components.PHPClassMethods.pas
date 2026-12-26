/// The methods of a TPHPClass.
unit PhpExt.Components.PHPClassMethods;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.PHPClassMethod;

type
  TPHPClassMethods = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TPHPClassMethod;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TPHPClassMethod;
    /// Case-insensitive, like PHP. Nil when unknown.
    function ByName(const AName: string): TPHPClassMethod;
    property Items[Index: Integer]: TPHPClassMethod read GetItem; default;
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};

constructor TPHPClassMethods.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TPHPClassMethod);
end;

function TPHPClassMethods.Add: TPHPClassMethod;
begin
  Result := TPHPClassMethod(inherited Add);
end;

function TPHPClassMethods.ByName(const AName: string): TPHPClassMethod;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    if SameText(Items[I].Name, AName) then
      Exit(Items[I]);
  Result := nil;
end;

function TPHPClassMethods.GetItem(Index: Integer): TPHPClassMethod;
begin
  Result := TPHPClassMethod(inherited GetItem(Index));
end;

end.
