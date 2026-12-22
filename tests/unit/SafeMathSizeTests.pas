unit SafeMathSizeTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Core.SafeMath;

procedure RejectsProductOverflow;
var R: NativeUInt;
begin
  Check(not TryMulSize(High(NativeUInt), 2, R), 'must fail');
end;

procedure RejectsSizeSumOverflow;
var R: NativeUInt;
begin
  Check(not TryAddSize(High(NativeUInt), 1, R), 'must fail');
end;

initialization
  Test('size multiply rejects overflow', RejectsProductOverflow);
  Test('size add rejects overflow', RejectsSizeSumOverflow);

end.
