unit RegistryTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  TestKit, PhpExt.Core.Types, PhpExt.Core.Signature, PhpExt.Core.Registry,
  PhpExt.Core.ExtensionError, PhpExt.Core.ArgumentList;

function Dummy(const Args: IArgumentList): TPhpValue;
begin
  Result := TPhpValue.Null;
end;

procedure AddDuplicate;
var R: TFunctionRegistry;
begin
  R := TFunctionRegistry.Create;
  try
    R.Add('f', [], ptMixed, Dummy);
    R.Add('F', [], ptMixed, Dummy);
  finally
    R.Free;
  end;
end;

procedure FindsIgnoringCase;
var R: TFunctionRegistry;
begin
  R := TFunctionRegistry.Create;
  try
    R.Add('my_func', [], ptMixed, Dummy);
    Check(R.Find('MY_FUNC') <> nil, 'not found');
  finally
    R.Free;
  end;
end;

procedure RejectsDuplicates;
begin
  CheckRaises(AddDuplicate, EPhpExtension);
end;

procedure RejectsBadNames;
begin
  Check(not IsValidPhpIdentifier('1abc'), 'leading digit');
  Check(not IsValidPhpIdentifier('a b'), 'space');
  Check(not IsValidPhpIdentifier(''), 'empty');
end;

initialization
  Test('registry finds names ignoring case', FindsIgnoringCase);
  Test('registry rejects duplicate names', RejectsDuplicates);
  Test('registry rejects invalid identifiers', RejectsBadNames);

end.
