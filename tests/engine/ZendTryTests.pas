unit ZendTryTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Engine.Bailout;

var
  Trail: Integer;

procedure Succeed(Data: Pointer);
begin
  Trail := Trail + 1;
end;

procedure Fail(Data: Pointer);
begin
  zend_bailout;
  Trail := Trail + 100; { never reached }
end;

procedure Nested(Data: Pointer);
var Inner: TZendFrame;
begin
  zend_try(Inner, Fail, nil);
  if zend_catch(Inner) then
    Trail := Trail + 10;
  zend_end_try(Inner);
  zend_bailout;
end;

procedure RunsBody;
var F: TZendFrame;
begin
  Trail := 0;
  Check(zend_first_try(F, Succeed, nil), 'no bailout expected');
  zend_end_try(F);
  CheckEquals(1, Trail);
end;

procedure CatchesBailout;
var F: TZendFrame;
begin
  Trail := 0;
  Check(not zend_first_try(F, Fail, nil), 'bailout expected');
  Check(zend_catch(F), 'zend_catch');
  zend_end_try(F);
  CheckEquals(0, Trail);
end;

procedure RestoresOuterTarget;
var F: TZendFrame;
begin
  Trail := 0;
  Check(not zend_first_try(F, Nested, nil), 'outer bailout expected');
  zend_end_try(F);
  CheckEquals(10, Trail);
end;

initialization
  Test('zend_first_try runs the body', RunsBody);
  Test('zend_bailout returns to zend_catch', CatchesBailout);
  Test('nested zend_try restores the outer target', RestoresOuterTarget);

end.
