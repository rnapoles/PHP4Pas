unit ValueLimitTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Core.Types, PhpExt.Core.Arrays, PhpExt.Zend.Marshal,
  PhpExt.Core.ExtensionError, PhpExt.Core.PhpArray;

procedure TooDeep;
var A, B: IPhpArray; I: Integer;
begin
  A := NewPhpArray;
  for I := 1 to MaxArrayDepth + 1 do
  begin
    B := NewPhpArray;
    B.Append(ArrayValue(A));
    A := B;
  end;
  ValidateValue(ArrayValue(A));
end;

procedure RejectsDeepArrays;
begin
  CheckRaises(TooDeep, EPhpExtension);
end;

initialization
  Test('a result nested too deeply is rejected', RejectsDeepArrays);

end.
