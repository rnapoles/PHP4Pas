unit InheritanceBuildTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  TestKit, PhpExt.Core.Types, PhpExt.Core.Signature, PhpExt.Core.ExtensionError,
  PhpExt.Core.ModuleDefinition, PhpExt.Components.PHPExtension,
  PhpExt.Components.ExtensionBuilder, PhpExt.Components.PHPClass;

procedure PutsParentFirst;
var
  E: TPHPExtension;
  Child, Base: TPHPClass;
  M: TModuleDefinition;
begin
  E := TPHPExtension.Create(nil);
  Child := TPHPClass.Create(E);
  Base := TPHPClass.Create(E);
  M := nil;
  try
    E.ModuleName := 'm';
    Child.PHPClassName := 'Child';
    Child.ParentClass := 'Base';
    Child.Extension := E;
    Base.PHPClassName := 'Base';
    Base.Extension := E;
    M := BuildExtensionDefinition(E);
    Check(M.Classes.Find('Child').Parent = M.Classes.Find('Base'), 'parent');
  finally
    M.Free;
    E.Free;
  end;
end;

procedure BuildCycle;
var
  E: TPHPExtension;
  A: TPHPClass;
begin
  E := TPHPExtension.Create(nil);
  try
    E.ModuleName := 'm';
    A := TPHPClass.Create(E);
    A.PHPClassName := 'A';
    A.ParentClass := 'A';
    A.Extension := E;
    BuildExtensionDefinition(E).Free;
  finally
    E.Free;
  end;
end;

procedure RejectsCycle;
begin
  CheckRaises(BuildCycle, EPhpExtension);
end;

initialization
  Test('builder registers a parent before its child', PutsParentFirst);
  Test('builder rejects circular inheritance', RejectsCycle);

end.
