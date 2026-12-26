unit PhpClassComponentTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  TestKit, PhpExt.Core.Types, PhpExt.Core.Signature, PhpExt.Core.ExtensionError,
  PhpExt.Core.ModuleDefinition, PhpExt.Components.PHPExtension,
  PhpExt.Components.PHPClass, PhpExt.Components.ClassProperty,
  PhpExt.Components.ExtensionBuilder;

procedure DeclaresTypedProperties;
var
  E: TPHPExtension;
  C: TPHPClass;
  M: TModuleDefinition;
  P: TClassProperty;
begin
  E := TPHPExtension.Create(nil);
  C := TPHPClass.Create(nil);
  M := nil;
  try
    E.ModuleName := 'm';
    C.PHPClassName := 'Box';
    C.Extension := E;
    P := C.Properties.Add;
    P.Name := 'size';
    P.PropertyType := ptInt;
    P.AsInteger := 7;
    M := BuildExtensionDefinition(E);
    CheckEquals(7, M.Classes.Find('Box').Properties[0].Default.Int);
  finally
    M.Free;
    C.Free;
    E.Free;
  end;
end;

procedure ConvertBadNumber;
var
  C: TPHPClass;
  P: TClassProperty;
begin
  C := TPHPClass.Create(nil);
  try
    P := C.Properties.Add;
    P.PropertyType := ptInt;
    P.AsString := 'abc';
    P.DefaultValue;
  finally
    C.Free;
  end;
end;

procedure RejectsTextForAnIntProperty;
begin
  CheckRaises(ConvertBadNumber, EPhpExtension);
end;

procedure ForgetsAFreedClass;
var
  E: TPHPExtension;
  C: TPHPClass;
begin
  E := TPHPExtension.Create(nil);
  try
    C := TPHPClass.Create(nil);
    C.Extension := E;
    C.Free;
    CheckEquals(0, E.ClassCount);
  finally
    E.Free;
  end;
end;

initialization
  Test('class component declares typed properties', DeclaresTypedProperties);
  Test('int property rejects a non numeric default', RejectsTextForAnIntProperty);
  Test('extension forgets a freed class', ForgetsAFreedClass);

end.
