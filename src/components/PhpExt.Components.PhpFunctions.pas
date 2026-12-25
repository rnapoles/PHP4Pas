/// The functions of a TPHPLibrary.
unit PhpExt.Components.PhpFunctions;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.PhpFunction;

type
  TPHPFunctions = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TPHPFunction;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TPHPFunction;
    property Items[Index: Integer]: TPHPFunction read GetItem; default;
  end;

implementation

constructor TPHPFunctions.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TPHPFunction);
end;

function TPHPFunctions.Add: TPHPFunction;
begin
  Result := TPHPFunction(inherited Add);
end;

function TPHPFunctions.GetItem(Index: Integer): TPHPFunction;
begin
  Result := TPHPFunction(inherited GetItem(Index));
end;

end.
