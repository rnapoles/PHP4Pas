/// The constants of a script.
unit PhpExt.Components.Constants;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.ValueItems, PhpExt.Components.Constant;

type
  TPHPConstants = class(TPHPValueItems)
  private
    function GetItem(Index: Integer): TPHPConstant;
    procedure SetItem(Index: Integer; Value: TPHPConstant);
  public
    constructor Create(AOwner: TPersistent);
    function Add: TPHPConstant;
    /// nil when unknown.
    function ByName(const AName: string): TPHPConstant;
    property Items[Index: Integer]: TPHPConstant read GetItem write SetItem; default;
  end;

implementation

constructor TPHPConstants.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TPHPConstant);
end;

function TPHPConstants.Add: TPHPConstant;
begin
  Result := TPHPConstant(inherited Add);
end;

function TPHPConstants.ByName(const AName: string): TPHPConstant;
var
  I: Integer;
begin
  I := IndexOf(AName);
  if I < 0 then
    Result := nil
  else
    Result := Items[I];
end;

function TPHPConstants.GetItem(Index: Integer): TPHPConstant;
begin
  Result := TPHPConstant(inherited GetItem(Index));
end;

procedure TPHPConstants.SetItem(Index: Integer; Value: TPHPConstant);
begin
  inherited SetItem(Index, Value);
end;

end.
