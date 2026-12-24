/// The host module appears in phpinfo().
unit HostInfoTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, HostFixture;

procedure ListsHostModule;
begin
  Check(Pos(RawByteString('pas_host support'),
    Run('<?php phpinfo(INFO_MODULES);').Output) > 0, 'section missing');
end;

initialization
  Test('phpinfo lists the host module', ListsHostModule);

end.
