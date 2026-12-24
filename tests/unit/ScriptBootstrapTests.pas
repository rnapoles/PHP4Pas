unit ScriptBootstrapTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  TestKit, PhpExt.Embed.Contracts, PhpExt.Embed.Script,
  PhpExt.Embed.EmbedError;

procedure EncodesValues;
var V: TStrings; Code: RawByteString;
begin
  V := TStringList.Create;
  try
    V.Add('x="; evil(); "');
    Code := BuildBootstrap(V, 'f.php');
    Check(Pos(RawByteString('evil'), Code) = 0, 'value leaked into code');
  finally
    V.Free;
  end;
end;

procedure BadName;
var V: TStrings;
begin
  V := TStringList.Create;
  try
    V.Add('a;b=1');
    BuildBootstrap(V, 'f.php');
  finally
    V.Free;
  end;
end;

procedure RejectsInjectedName;
begin
  CheckRaises(BadName, EPhpEmbed);
end;

initialization
  Test('bootstrap never emits a variable value as code', EncodesValues);
  Test('bootstrap rejects an invalid variable name', RejectsInjectedName);

end.
