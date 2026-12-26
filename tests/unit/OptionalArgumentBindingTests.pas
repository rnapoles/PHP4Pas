unit OptionalArgumentBindingTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, TestArguments, PhpExt.Core.Types,
  PhpExt.Components.FunctionParams, PhpExt.Components.ArgumentBinder;

procedure MarksSuppliedArguments;
var
  Declared, Call: TFunctionParams;
begin
  Declared := TFunctionParams.Create(nil);
  Call := nil;
  try
    Declared.Add.Name := 'p';
    Call := CreateCallParams(Declared, Args([TPhpValue.FromString('x')]));
    Check(Call[0].Supplied, 'not marked as supplied');
    Check(not Declared[0].Supplied, 'declaration was modified');
  finally
    Call.Free;
    Declared.Free;
  end;
end;

initialization
  Test('a passed argument is marked as supplied', MarksSuppliedArguments);

end.
