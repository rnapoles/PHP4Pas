unit VariantArrayTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.Variants{$ELSE}Variants{$ENDIF},
  TestKit, PhpExt.Core.Types, PhpExt.Core.PhpArray, PhpExt.Core.Arrays,
  PhpExt.Core.ExtensionError, PhpExt.Components.VariantValues;

procedure ReturnsVariantArraysAsLists;
var
  Items: IPhpArray;
begin
  Items := ArrayOf(FromVariant(VarArrayOf([1, VarArrayOf(['a'])])));
  CheckEquals(2, Items.Count);
  CheckEquals(1, ArrayOf(Items.Value(1)).Count);
end;

procedure ReturnsPhpArraysUnchanged;
var
  Items: IPhpArray;
begin
  Items := NewPhpArray;
  Items.PutStr('total', TPhpValue.FromInt(5));
  CheckEquals(5, ArrayOf(FromVariant(ArrayToVariant(Items))).Value(0).Int);
end;

procedure ConvertMatrix;
begin
  FromVariant(VarArrayCreate([0, 1, 0, 1], varVariant));
end;

procedure RejectsMultiDimensionalArrays;
begin
  CheckRaises(ConvertMatrix, EPhpExtension);
end;

initialization
  Test('a variant array returns as a PHP list', ReturnsVariantArraysAsLists);
  Test('a PHP array returns through a variant', ReturnsPhpArraysUnchanged);
  Test('a multi dimensional variant array is rejected', RejectsMultiDimensionalArrays);

end.
