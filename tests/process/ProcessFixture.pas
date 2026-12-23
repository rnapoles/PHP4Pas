/// Path of the PHP executable under test, taken from the command line.
unit ProcessFixture;

{$I ../../src/PhpExt.inc}

interface

uses
  PhpExt.Embed.Contracts;

function Run(const Code: RawByteString; TimeoutMs: Cardinal = 30000): TPhpRunResult;

implementation

uses
  PhpExt.Embed.Script, PhpExt.Process.Runtime;

function Run(const Code: RawByteString; TimeoutMs: Cardinal): TPhpRunResult;
begin
  Result := RunScript(TPhpProcessRuntime.Create(ParamStr(1), nil, TimeoutMs), Code, nil);
end;

end.
