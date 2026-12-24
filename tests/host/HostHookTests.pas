/// Module and request hooks.
unit HostHookTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, HostFixture;

procedure RunsHooksPerRequest;
var
  Starts, Stops: Integer;
begin
  Starts := Hooks.Starts;
  Stops := Hooks.Stops;
  Run('<?php');
  CheckEquals(1, Hooks.Modules);
  CheckEquals(Starts + 1, Hooks.Starts);
  CheckEquals(Stops + 1, Hooks.Stops);
end;

initialization
  Test('each run starts and stops one request', RunsHooksPerRequest);

end.
