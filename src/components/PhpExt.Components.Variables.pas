/// The variables of a script.
unit PhpExt.Components.Variables;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.ValueItems, PhpExt.Components.Variable;

type
  TPHPVariables = class(TPHPValueItems)
  private
    function GetItem(Index: Integer): TPHPVariable;
    procedure SetItem(Index: Integer; Value: TPHPVariable);
  public
    constructor Create(AOwner: TPersistent);
    function Add: TPHPVariable;
    /// Adds "name=value".
    function AddRawString(const Line: string): TPHPVariable;
    /// nil when unknown.
    function ByName(const AName: string): TPHPVariable;
    property Items[Index: Integer]: TPHPVariable read GetItem write SetItem; default;
  end;

implementation

uses
  PhpExt.Embed.EmbedError;

constructor TPHPVariables.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TPHPVariable);
end;

function TPHPVariables.Add: TPHPVariable;
begin
  Result := TPHPVariable(inherited Add);
end;

function TPHPVariables.AddRawString(const Line: string): TPHPVariable;
var
  Split: Integer;
begin
  Split := Pos('=', Line);
  if Split < 2 then
    raise EPhpEmbed.Create('Invalid variable: expected name=value');
  Result := Add;
  Result.Name := Copy(Line, 1, Split - 1);
  Result.Value := Copy(Line, Split + 1, MaxInt);
end;

function TPHPVariables.ByName(const AName: string): TPHPVariable;
var
  I: Integer;
begin
  I := IndexOf(AName);
  if I < 0 then
    Result := nil
  else
    Result := Items[I];
end;

function TPHPVariables.GetItem(Index: Integer): TPHPVariable;
begin
  Result := TPHPVariable(inherited GetItem(Index));
end;

procedure TPHPVariables.SetItem(Index: Integer; Value: TPHPVariable);
begin
  inherited SetItem(Index, Value);
end;

end.
