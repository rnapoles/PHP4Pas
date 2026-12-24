unit ProcessSettingsTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  TestKit, PhpExt.Embed.Script, PhpExt.Process.Runtime;

{ without its quotes, PHP would read the part after ';' as an ini comment }
procedure KeepsQuotedValue;
var
  Settings: TStrings;
begin
  Settings := TStringList.Create;
  try
    Settings.Add('user_agent="a;b c"');
    CheckEquals(RawByteString('a;b c'), RunScript(
      TPhpProcessRuntime.Create(ParamStr(1), Settings),
      '<?php echo ini_get("user_agent");', nil).Output);
  finally
    Settings.Free;
  end;
end;

initialization
  Test('a quoted setting reaches PHP unchanged', KeepsQuotedValue);

end.
