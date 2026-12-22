unit SafeMathAddTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Core.SafeMath;

procedure AddsValues;
var R: Int64;
begin
  Check(TryAddInt64(2, -5, R), 'must succeed');
  CheckEquals(-3, R);
end;

procedure RejectsOverflow;
var R: Int64;
begin
  Check(not TryAddInt64(High(Int64), 1, R), 'must fail');
end;

procedure RejectsUnderflow;
var R: Int64;
begin
  Check(not TryAddInt64(Low(Int64), -1, R), 'must fail');
end;

initialization
  Test('add returns the sum', AddsValues);
  Test('add rejects overflow', RejectsOverflow);
  Test('add rejects underflow', RejectsUnderflow);

end.
