unit EngineFailureTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, EngineFixture, PhpExt.Embed.Contracts, PhpExt.Embed.Errors;

procedure Expect(const Code, Message: RawByteString);
var I: Integer; R: TPhpRunResult;
begin
  for I := 0 to High(Runtimes) do
  begin
    R := Run(Runtimes[I], Code);
    Check(not R.Success, 'must fail: ' + string(Code));
    Check(HasFailure(R.Errors), 'no structured error');
    Check(Pos(string(Message), R.Errors[0].Message) > 0,
      'unexpected message: ' + R.Errors[0].Message);
    Check((R.Errors[0].FileName = 'script.php') and (R.Errors[0].Line = 1), 'location');
    Check(R.Output = '', 'error text in output: ' + string(R.Output));
    R := Run(Runtimes[I], '<?php echo "ok";');
    Check(R.Success and (R.Output = 'ok'), 'engine did not recover');
  end;
end;

procedure UndefinedFunction;
begin
  Expect('<?php missing();', 'undefined function');
end;

procedure UncaughtException;
begin
  Expect('<?php throw new Exception("boom");', 'boom');
end;

procedure ParseError;
begin
  Expect('<?php echo (;', 'syntax error');
end;

procedure MemoryLimit;
begin
  Expect('<?php ini_set("memory_limit","8M"); str_repeat("a", 100000000);', 'memory size');
end;

initialization
  Test('an undefined function is reported and survived', UndefinedFunction);
  Test('an uncaught exception is reported and survived', UncaughtException);
  Test('a parse error is reported and survived', ParseError);
  Test('a memory limit bailout is survived', MemoryLimit);

end.
