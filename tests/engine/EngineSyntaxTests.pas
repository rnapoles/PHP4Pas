unit EngineSyntaxTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, EngineFixture, PhpExt.Embed.Contracts, PhpExt.Embed.Script, PhpExt.Embed.Errors;

procedure AcceptsWithoutRunning;
var R: TPhpRunResult;
begin
  R := CheckScript(Runtimes[0], '<?php echo "ran";');
  Check(R.Success, 'valid code');
  Check(Pos(RawByteString('ran'), R.Output) = 0, 'code was executed');
end;

procedure RejectsSyntaxError;
var R: TPhpRunResult;
begin
  R := CheckScript(Runtimes[0], '<?php function (');
  Check(not R.Success, 'invalid code');
  Check((Length(R.Errors) = 1) and (R.Errors[0].Kind = pekParse), 'no parse error');
  CheckEquals(1, R.Errors[0].Line);
  Check(Run(Runtimes[0], '<?php echo 1;').Success, 'engine did not recover');
end;

initialization
  Test('CheckSyntax does not execute the script', AcceptsWithoutRunning);
  Test('CheckSyntax reports a syntax error', RejectsSyntaxError);

end.
