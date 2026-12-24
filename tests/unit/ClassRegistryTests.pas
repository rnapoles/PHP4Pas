unit ClassRegistryTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Core.Types, PhpExt.Core.Signature,
  PhpExt.Core.ExtensionError, PhpExt.Core.ArgumentList, PhpExt.Core.PhpObject, PhpExt.Core.ClassDefinition, PhpExt.Core.ClassRegistry;

function Dummy(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
begin
  Result := TPhpValue.Null;
end;

procedure AddDuplicate;
var R: TClassRegistry;
begin
  R := TClassRegistry.Create;
  try
    R.Add('A');
    R.Add('a');
  finally
    R.Free;
  end;
end;

procedure RejectsDuplicateClass;
begin
  CheckRaises(AddDuplicate, EPhpExtension);
end;

procedure FindsMethodIgnoringCase;
var R: TClassRegistry; C: TClassDefinition;
begin
  R := TClassRegistry.Create;
  try
    C := R.Add('A');
    C.AddMethod('doIt', [], ptMixed, Dummy);
    Check(C.FindMethod('DOIT') <> nil, 'not found');
  finally
    R.Free;
  end;
end;

initialization
  Test('class registry rejects duplicate classes', RejectsDuplicateClass);
  Test('class finds methods ignoring case', FindsMethodIgnoringCase);

end.
