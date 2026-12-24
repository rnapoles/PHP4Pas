unit ArgumentBindingTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Core.Types, PhpExt.Core.Signature, PhpExt.Core.Arguments,
  PhpExt.Core.ExtensionError, PhpExt.Core.ArgumentError, PhpExt.Core.ArgumentList;

function Bind(const Values: array of TPhpValue; const Present: array of Boolean): IArgumentList;
var S: TPhpSignature;
begin
  S := TPhpSignature.Create('f', [Param('a', ptFloat),
    Param('b', ptInt).WithDefault(TPhpValue.FromInt(9))], ptMixed);
  try
    Result := BindArguments(S, Values, Present);
  finally
    S.Free;
  end;
end;

procedure UsesDefault;
var A: IArgumentList;
begin
  A := Bind([TPhpValue.FromInt(1)], [True]);
  CheckEquals(9, A.AsInt(1));
  Check(not A.Supplied(1), 'not supplied');
end;

procedure PassNull;
begin
  Bind([TPhpValue.Null], [True]);
end;

procedure WriteByValue;
begin
  Bind([TPhpValue.FromInt(1)], [True]).SetRef(0, TPhpValue.FromInt(2));
end;

procedure RejectsNull;
begin
  CheckRaises(PassNull, EPhpArgument);
end;

procedure ProtectsByValue;
begin
  CheckRaises(WriteByValue, EPhpExtension);
end;

initialization
  Test('binding applies the default of a missing argument', UsesDefault);
  Test('binding rejects null for a non-nullable parameter', RejectsNull);
  Test('binding refuses to assign a by-value parameter', ProtectsByValue);

end.
