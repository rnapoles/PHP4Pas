unit QuantityTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Core.Settings;

procedure ParsesSuffix;
var V: Int64;
begin
  Check(TryParseQuantity('16K', V), 'parse');
  CheckEquals(16384, V);
end;

procedure RejectsOverflow;
var V: Int64;
begin
  Check(not TryParseQuantity('9223372036854775807G', V), 'overflow');
  Check(not TryParseQuantity('abc', V), 'text');
end;

initialization
  Test('quantity suffixes are applied', ParsesSuffix);
  Test('quantity overflow and garbage are rejected', RejectsOverflow);

end.
