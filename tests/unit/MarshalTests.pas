unit MarshalTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Core.Types, PhpExt.Zend.Abi, PhpExt.Zend.Api, PhpExt.Zend.Marshal;

procedure WritesInteger;
var Api: TZendApi; Z: TZval;
begin
  FillChar(Api, SizeOf(Api), 0);
  WriteValue(Api, @Z, TPhpValue.FromInt(42));
  CheckEquals(IS_LONG, Z.TypeInfo);
  CheckEquals(42, Z.Value.Lval);
end;

procedure WritesBoolean;
var Api: TZendApi; Z: TZval;
begin
  FillChar(Api, SizeOf(Api), 0);
  WriteValue(Api, @Z, TPhpValue.FromBool(True));
  CheckEquals(IS_TRUE, Z.TypeInfo);
end;

initialization
  Test('marshal writes an int zval', WritesInteger);
  Test('marshal writes a bool zval', WritesBoolean);

end.
