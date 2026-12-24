unit PhpExt.Embed.PhpRuntime;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Embed.Contracts;

type
  IPhpRuntime = interface
    ['{8A0F4D0E-52C4-4F5B-AE8B-3C1D7C2A9E41}']
    function RunFile(const FileName: string): TPhpRunResult;
    /// Compiles without executing. Success is False on a syntax error.
    function CheckSyntax(const FileName: string): TPhpRunResult;
  end;


implementation

end.
