unit DynamicArrayTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Core.DynamicArray;

procedure PopsLastPushed;
var A: TSafeArray<Integer>;
begin
  A.Init(20);
  A.Push(1);
  A.Push(2);
  CheckEquals(2, A.Pop);
  CheckEquals(1, A.Count);
end;

procedure PopEmpty;
var A: TSafeArray<Integer>;
begin
  A.Init(1);
  A.Pop;
end;

procedure ReadOutside;
var A: TSafeArray<Integer>;
begin
  A.Init(1);
  A.Get(0);
end;

procedure PushOverLimit;
var A: TSafeArray<Integer>;
begin
  A.Init(0);
  A.Push(1);
end;

procedure RejectsPopOnEmpty;
begin
  CheckRaises(PopEmpty, EDynamicArray);
end;

procedure RejectsBadIndex;
begin
  CheckRaises(ReadOutside, EDynamicArray);
end;

procedure EnforcesLimit;
begin
  CheckRaises(PushOverLimit, EDynamicArray);
end;

initialization
  Test('array pops the last item', PopsLastPushed);
  Test('array rejects pop when empty', RejectsPopOnEmpty);
  Test('array rejects an index out of bounds', RejectsBadIndex);
  Test('array enforces its limit', EnforcesLimit);

end.
