/// Methods that scripts may call, registered per class.
unit PhpExt.Components.ObjectMethods;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Core.Types;

type
  TPhpObjectMethod = function(Instance: TPersistent;
    const Args: array of TPhpValue): TPhpValue;

/// Also applies to descendants; a later registration wins.
procedure RegisterPhpMethod(AClass: TClass; const Name: string;
  Method: TPhpObjectMethod);
/// nil when the instance has no such method. Names ignore case, as in PHP.
function FindPhpMethod(Instance: TPersistent; const Name: string): TPhpObjectMethod;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};

var
  GMethods: array of record
    Owner: TClass;
    Name: string;
    Method: TPhpObjectMethod;
  end;

procedure RegisterPhpMethod(AClass: TClass; const Name: string;
  Method: TPhpObjectMethod);
var
  Index: Integer;
begin
  Index := Length(GMethods);
  SetLength(GMethods, Index + 1);
  GMethods[Index].Owner := AClass;
  GMethods[Index].Name := Name;
  GMethods[Index].Method := Method;
end;

function FindPhpMethod(Instance: TPersistent; const Name: string): TPhpObjectMethod;
var
  I: Integer;
begin
  for I := High(GMethods) downto 0 do
    if (Instance is GMethods[I].Owner) and SameText(GMethods[I].Name, Name) then
    begin
      { assigned, not passed to Exit: Delphi would call it there }
      Result := GMethods[I].Method;
      Exit;
    end;
  Result := nil;
end;

end.
