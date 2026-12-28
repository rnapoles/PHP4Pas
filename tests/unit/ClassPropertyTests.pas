unit ClassPropertyTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Core.ExtensionError, PhpExt.Core.Types, PhpExt.Core.Signature,
  PhpExt.Core.Members, PhpExt.Core.ClassDefinition, PhpExt.Core.ClassRegistry;

procedure WrongDefault;
var
  R: TClassRegistry;
begin
  R := TClassRegistry.Create;
  try
    R.Add('C').AddTypedProperty('n', ptInt, TPhpValue.FromString('x'));
  finally
    R.Free;
  end;
end;
procedure WidensDefault;
var
  R: TClassRegistry;
  A: TClassDefinition;
begin
  R := TClassRegistry.Create;
  try
    A := R.Add('C');
    A.AddTypedProperty('f', ptFloat, TPhpValue.FromInt(2));
    Check(A.Properties[0].Default.Kind = pvFloat, 'int default must become float');
  finally
    R.Free;
  end;
end;

procedure RejectsWrongDefault;
begin
  CheckRaises(WrongDefault, EPhpExtension);
end;

initialization
  Test('a typed property rejects a mismatched default', RejectsWrongDefault);
  Test('a float property stores an int default as float', WidensDefault);
end.
