unit ConstantRegistryTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Core.Types, PhpExt.Core.Constants,
  PhpExt.Core.ExtensionError;

procedure AddArray;
var R: TConstantRegistry;
begin
  R := TConstantRegistry.Create;
  try
    R.Add('A', TPhpValue.Null);
  finally
    R.Free;
  end;
end;

procedure RejectsNonScalar;
begin
  CheckRaises(AddArray, EPhpExtension);
end;

initialization
  Test('constants must be scalar', RejectsNonScalar);

end.
