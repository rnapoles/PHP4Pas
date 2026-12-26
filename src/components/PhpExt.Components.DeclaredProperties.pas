/// The properties a method of a class may access, inherited ones included.
unit PhpExt.Components.DeclaredProperties;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Components.PHPClass, PhpExt.Components.PHPExtension,
  PhpExt.Components.PHPPropertyValues;

/// Private properties of parents are excluded, as in PHP.
function DeclaredProperties(Extension: TPHPExtension; Owner: TPHPClass;
  Statics: Boolean): TClassPropertyArray;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.Members;

function ParentOf(Extension: TPHPExtension; Child: TPHPClass): TPHPClass;
var
  I: Integer;
begin
  Result := nil;
  if Child.ParentClass = '' then
    Exit;
  for I := 0 to Extension.ClassCount - 1 do
    if (Extension.Classes[I] is TPHPClass) and
      SameText(TPHPClass(Extension.Classes[I]).PHPClassName, Child.ParentClass) then
      Exit(TPHPClass(Extension.Classes[I]));
end;

{ Call only after OrderedTypes has rejected cycles. }
function DeclaredProperties(Extension: TPHPExtension; Owner: TPHPClass;
  Statics: Boolean): TClassPropertyArray;
var
  Current: TPHPClass;
  I, Count: Integer;
begin
  Count := 0;
  Result := nil;
  Current := Owner;
  while Current <> nil do
  begin
    for I := 0 to Current.Properties.Count - 1 do
      if (Current.Properties[I].IsStatic = Statics) and
        ((Current = Owner) or (Current.Properties[I].Visibility <> viPrivate)) then
      begin
        SetLength(Result, Count + 1);
        Result[Count] := Current.Properties[I];
        Inc(Count);
      end;
    Current := ParentOf(Extension, Current);
  end;
end;

end.
