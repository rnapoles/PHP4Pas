/// The methods of a TPHPInterface.
unit PhpExt.Components.PHPInterfaceMethods;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.PHPInterfaceMethod;

type
  TPHPInterfaceMethods = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TPHPInterfaceMethod;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TPHPInterfaceMethod;
    property Items[Index: Integer]: TPHPInterfaceMethod read GetItem; default;
  end;

implementation

constructor TPHPInterfaceMethods.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TPHPInterfaceMethod);
end;

function TPHPInterfaceMethods.Add: TPHPInterfaceMethod;
begin
  Result := TPHPInterfaceMethod(inherited Add);
end;

function TPHPInterfaceMethods.GetItem(Index: Integer): TPHPInterfaceMethod;
begin
  Result := TPHPInterfaceMethod(inherited GetItem(Index));
end;

end.
