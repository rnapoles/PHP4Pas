/// Registers Pascal classes as internal PHP classes during module startup.
unit PhpExt.Zend.Classes;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Classes, PhpExt.Zend.Abi, PhpExt.Zend.Api;

/// Classes must outlive the module.
procedure AttachClasses(Entry: PZendModuleEntry; const Api: TZendClassApi;
  Classes: TClassRegistry; Handler: TZifHandler);

implementation

uses
  {$IFNDEF FPC}System.Generics.Collections{$ELSE}Generics.Collections{$ENDIF},
  PhpExt.Core.Types, PhpExt.Core.Registry, PhpExt.Zend.Module;

var
  GApi: TZendClassApi;
  GClasses: TClassRegistry;
  GHandler: TZifHandler;
  GTables: TObjectList<TFunctionTable>;

procedure DeclareProperty(Ce: Pointer; const Item: TPropertyDefinition);
var
  Name: PAnsiChar;
  Len: NativeUInt;
begin
  Name := PAnsiChar(Item.Name);
  Len := Length(Item.Name);
  case Item.Default.Kind of
    pvInt: GApi.DeclareLong(Ce, Name, Len, Item.Default.Int, ZendAccPrivate);
    pvString: GApi.DeclareString(Ce, Name, Len, PAnsiChar(Item.Default.Str),
      Length(Item.Default.Str), ZendAccPrivate);
  else
    GApi.DeclareNull(Ce, Name, Len, ZendAccPrivate);
  end;
end;

procedure RegisterOne(Definition: TClassDefinition);
var
  Buffer: array[0..ClassBufferSize - 1] of Byte;
  Signatures: array of TFunctionDefinition;
  Table: TFunctionTable;
  Item: TPropertyDefinition;
  I: Integer;
begin
  SetLength(Signatures, Definition.Methods.Count);
  for I := 0 to High(Signatures) do
    Signatures[I] := Definition.Methods[I].Signature;
  Table := TFunctionTable.Create(Signatures, GHandler, ZendAccPublic);
  GTables.Add(Table);

  FillChar(Buffer, SizeOf(Buffer), 0);
  PPointer(@Buffer[ClassNameOffset])^ :=
    GApi.InternString(PAnsiChar(Definition.Name), Length(Definition.Name), True);
  PPointer(@Buffer[ClassFunctionsOffset])^ := Table.First;
  if ClassHandlersOffset > 0 then
    PPointer(@Buffer[ClassHandlersOffset])^ := GApi.StdHandlers;

  Definition.Entry := GApi.RegisterClass(@Buffer, nil);
  for Item in Definition.Properties do
    DeclareProperty(Definition.Entry, Item);
end;

function ModuleStartup(Kind, ModuleNumber: Integer): Integer; cdecl;
var
  Definition: TClassDefinition;
begin
  Result := ZendSuccess;
  try
    for Definition in GClasses.Items do
      RegisterOne(Definition);
  except
    Result := -1;
  end;
end;

procedure AttachClasses(Entry: PZendModuleEntry; const Api: TZendClassApi;
  Classes: TClassRegistry; Handler: TZifHandler);
begin
  GApi := Api;
  GClasses := Classes;
  GHandler := Handler;
  Entry.ModuleStartup := @ModuleStartup;
end;

initialization
  GTables := TObjectList<TFunctionTable>.Create(True);

finalization
  GTables.Free;

end.
