unit ClassInterfaceTests;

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

procedure MissingMethod;
var
  R: TClassRegistry;
  A, B: TClassDefinition;
begin
  R := TClassRegistry.Create;
  try
    A := R.AddInterface('I');
    A.AddAbstractMethod('run', [], ptVoid);
    B := R.Add('C');
    B.AddInterface(A);
    ValidateClasses(R);
  finally
    R.Free;
  end;
end;

procedure RejectsMissingMethod;
begin
  CheckRaises(MissingMethod, EPhpExtension);
end;

initialization
  Test('a class must implement every interface method', RejectsMissingMethod);
end.
