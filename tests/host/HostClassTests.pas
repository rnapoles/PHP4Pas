/// Scripts use application classes.
unit HostClassTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, HostFixture;

procedure CallsApplicationMethod;
begin
  Application.Title := 'Main';
  CheckEquals(RawByteString('Main'), Run('<?php echo (new AppWindow)->title();').Output);
end;

initialization
  Test('a script calls a method of an application class', CallsApplicationMethod);

end.
