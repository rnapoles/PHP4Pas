/// Scripts call application functions.
unit HostFunctionTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, HostFixture;

procedure ReadsAndWritesApplicationState;
begin
  Application.Title := 'old';
  CheckEquals(RawByteString('old'), Run('<?php echo app_title(); app_set_title("new");').Output);
  CheckEquals(RawByteString('new'), Application.Title);
end;

initialization
  Test('a script reads and changes application state', ReadsAndWritesApplicationState);

end.
