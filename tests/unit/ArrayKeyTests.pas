unit ArrayKeyTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Core.Types, PhpExt.Core.Arrays,
  PhpExt.Core.PhpArray;

procedure NormalisesNumericKeys;
var A: IPhpArray;
begin
  A := NewPhpArray;
  A.PutStr('7', TPhpValue.FromInt(1));
  A.PutStr('07', TPhpValue.FromInt(2));
  Check(not A.Key(0).IsString, '7 is an integer key');
  Check(A.Key(1).IsString, '07 is a string key');
end;

procedure AppendsAfterHighestKey;
var A: IPhpArray;
begin
  A := NewPhpArray;
  A.PutInt(10, TPhpValue.Null);
  A.Append(TPhpValue.Null);
  CheckEquals(11, A.Key(1).Int);
end;

procedure ReplacesExistingKey;
var A: IPhpArray; V: TPhpValue;
begin
  A := NewPhpArray;
  A.PutStr('k', TPhpValue.FromInt(1));
  A.PutStr('k', TPhpValue.FromInt(2));
  CheckEquals(1, A.Count);
  Check(A.TryGet('k', V), 'missing');
  CheckEquals(2, V.Int);
end;

initialization
  Test('array stores numeric strings as integer keys', NormalisesNumericKeys);
  Test('array appends after the highest integer key', AppendsAfterHighestKey);
  Test('array replaces the value of an existing key', ReplacesExistingKey);

end.
