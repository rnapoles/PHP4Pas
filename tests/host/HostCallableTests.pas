unit HostCallableTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, HostFixture;

procedure RefusesCallableOfAnEarlierRequest;
begin
  Check(Run('<?php app_keep(fn() => 1);').Success, 'keep failed');
  CheckEquals(RawByteString('refused'), Run(
    '<?php try { app_call_kept(); } catch (Exception $e) { echo "refused"; }').Output);
  { releasing the old callable must not touch freed request memory }
  CheckEquals(RawByteString('ok'), Run('<?php app_keep(fn() => 2); echo "ok";').Output);
  CheckEquals(RawByteString('ok'), Run('<?php echo "ok";').Output);
end;

initialization
  Test('a callable does not outlive its request', RefusesCallableOfAnEarlierRequest);

end.
