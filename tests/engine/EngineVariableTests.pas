unit EngineVariableTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  TestKit, EngineFixture, PhpExt.Embed.Script;

procedure PassesVariables;
var V: TStrings; I: Integer;
begin
  V := TStringList.Create;
  try
    V.Add('name=O''Hara $x');
    for I := 0 to High(Runtimes) do
      CheckEquals(RawByteString('O''Hara $x'),
        RunScript(Runtimes[I], '<?php echo $name;', V).Output);
  finally
    V.Free;
  end;
end;

initialization
  Test('host variables arrive unchanged', PassesVariables);

end.
