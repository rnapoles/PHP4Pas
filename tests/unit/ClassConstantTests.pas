unit ClassConstantTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Core.ExtensionError, PhpExt.Core.Types, PhpExt.Core.ClassDefinition, PhpExt.Core.ClassRegistry;

procedure Twice;
var
  R: TClassRegistry;
  A: TClassDefinition;
begin
  R := TClassRegistry.Create;
  try
    A := R.Add('C');
    A.AddConstant('X', TPhpValue.FromInt(1));
    A.AddConstant('X', TPhpValue.FromInt(2));
  finally
    R.Free;
  end;
end;

procedure RejectsDuplicate;
begin
  CheckRaises(Twice, EPhpExtension);
end;

initialization
  Test('a class constant cannot be declared twice', RejectsDuplicate);
end.
