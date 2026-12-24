unit ClassInheritanceTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Core.ExtensionError, PhpExt.Core.Types, PhpExt.Core.Signature,
  PhpExt.Core.Members, PhpExt.Core.ArgumentList, PhpExt.Core.PhpObject,
  PhpExt.Core.ClassDefinition, PhpExt.Core.ClassRegistry, PhpExt.Core.ClassValidator;

function Dummy(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
begin
  Result := TPhpValue.Null;
end;

procedure ChildFirst;
var
  R: TClassRegistry;
  A, B: TClassDefinition;
begin
  R := TClassRegistry.Create;
  try
    B := R.Add('Child');
    A := R.Add('Base');
    B.Extends(A);
    ValidateClasses(R);
  finally
    R.Free;
  end;
end;
procedure NarrowedVisibility;
var
  R: TClassRegistry;
  A, B: TClassDefinition;
begin
  R := TClassRegistry.Create;
  try
    A := R.Add('Base');
    A.AddMethod('run', [], ptVoid, Dummy);
    B := R.Add('Child');
    B.Extends(A);
    B.AddMethod('run', [], ptVoid, Dummy, False, viPrivate);
    ValidateClasses(R);
  finally
    R.Free;
  end;
end;
procedure ThrowableChain;
var
  R: TClassRegistry;
  A, B: TClassDefinition;
begin
  R := TClassRegistry.Create;
  try
    A := R.Add('Base');
    A.ExtendsBuiltIn(bpException);
    B := R.Add('Child');
    B.Extends(A);
    Check(B.IsThrowable, 'child of an exception must be throwable');
  finally
    R.Free;
  end;
end;

procedure RejectsChildBeforeParent;
begin
  CheckRaises(ChildFirst, EPhpExtension);
end;

procedure RejectsNarrowing;
begin
  CheckRaises(NarrowedVisibility, EPhpExtension);
end;

initialization
  Test('a parent must be registered before its child', RejectsChildBeforeParent);
  Test('an override cannot narrow visibility', RejectsNarrowing);
  Test('throwability is inherited', ThrowableChain);
end.
