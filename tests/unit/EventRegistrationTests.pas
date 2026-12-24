/// Application methods as PHP functions.
unit EventRegistrationTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Core.Registry, PhpExt.Core.Signature,
  PhpExt.Core.ExtensionError;

procedure AddUnassigned;
var R: TFunctionRegistry;
begin
  R := TFunctionRegistry.Create;
  try
    R.AddEvent('f', [], ptVoid, nil);
  finally
    R.Free;
  end;
end;

procedure RejectsUnassignedEvent;
begin
  CheckRaises(AddUnassigned, EPhpExtension);
end;

initialization
  Test('registry rejects an unassigned event', RejectsUnassignedEvent);

end.
