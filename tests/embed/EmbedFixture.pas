/// The one engine shared by the embedding tests.
unit EmbedFixture;

{$I ../../src/PhpExt.inc}

interface

uses
  PhpExt.Embed.Contracts;

var
  Runtime: IPhpRuntime;

function Run(const Code: RawByteString): TPhpRunResult;

implementation

uses
  PhpExt.Embed.Script;

function Run(const Code: RawByteString): TPhpRunResult;
begin
  Result := RunScript(Runtime, Code, nil);
end;

end.
