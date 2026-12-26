/// Orders classes and interfaces so that every base comes first.
unit PhpExt.Components.TypeOrder;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.PHPExtension;

/// The caller owns the list. Raises on unknown names, duplicates and cycles.
function OrderedTypes(Extension: TPHPExtension): TList;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.ExtensionError, PhpExt.Components.PHPClass,
  PhpExt.Components.PHPInterface;

function TypeName(Item: TComponent): string;
begin
  if Item is TPHPClass then
    Result := TPHPClass(Item).PHPClassName
  else
    Result := TPHPInterface(Item).PHPInterfaceName;
end;

function FindType(Extension: TPHPExtension; const Name: string;
  Kind: TComponentClass): TComponent;
var
  I: Integer;
begin
  for I := 0 to Extension.ClassCount - 1 do
  begin
    Result := Extension.Classes[I];
    if (Result is Kind) and SameText(TypeName(Result), Name) then
      Exit;
  end;
  raise EPhpExtension.CreateFmt('Unknown base type %s', [Name]);
end;

procedure Visit(Extension: TPHPExtension; Item: TComponent; Done, Path: TList);
var
  I: Integer;
  Bases: TStrings;
begin
  if Done.IndexOf(Item) >= 0 then
    Exit;
  if Path.IndexOf(Item) >= 0 then
    raise EPhpExtension.CreateFmt('Circular inheritance at %s', [TypeName(Item)]);
  Path.Add(Item);
  if Item is TPHPClass then
  begin
    if TPHPClass(Item).ParentClass <> '' then
      Visit(Extension, FindType(Extension, TPHPClass(Item).ParentClass, TPHPClass),
        Done, Path);
    Bases := TPHPClass(Item).ImplementsInterfaces;
  end
  else
    Bases := TPHPInterface(Item).ExtendsInterfaces;
  for I := 0 to Bases.Count - 1 do
    Visit(Extension, FindType(Extension, Bases[I], TPHPInterface), Done, Path);
  Path.Remove(Item);
  Done.Add(Item);
end;

function OrderedTypes(Extension: TPHPExtension): TList;
var
  I: Integer;
  Path: TList;
begin
  Result := TList.Create;
  try
    Path := TList.Create;
    try
      for I := 0 to Extension.ClassCount - 1 do
        Visit(Extension, Extension.Classes[I], Result, Path);
    finally
      Path.Free;
    end;
  except
    Result.Free;
    raise;
  end;
end;

end.
