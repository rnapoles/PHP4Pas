unit EngineOutputTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, EngineFixture;

procedure CapturesOutput;
var I: Integer;
begin
  for I := 0 to High(Runtimes) do
    CheckEquals(RawByteString('a'#0'b'), Run(Runtimes[I],
      '<?php declare(strict_types=1); echo "a\0b";').Output);
end;

initialization
  Test('every engine method captures output', CapturesOutput);

end.
