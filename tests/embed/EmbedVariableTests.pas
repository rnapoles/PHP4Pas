unit EmbedVariableTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  TestKit, EmbedFixture, PhpExt.Embed.Script;

procedure PassesVariables;
var V: TStrings;
begin
  V := TStringList.Create;
  try
    V.Add('name=O''Hara $x');
    CheckEquals(RawByteString('O''Hara $x'), RunScript(Runtime, '<?php echo $name;', V).Output);
  finally
    V.Free;
  end;
end;

initialization
  Test('host variables arrive unchanged', PassesVariables);

end.
