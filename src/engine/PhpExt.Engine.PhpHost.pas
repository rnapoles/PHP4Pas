unit PhpExt.Engine.PhpHost;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Embed.Contracts,
  PhpExt.Engine.Api,
  PhpExt.Engine.Bailout;

type
  IPhpHost = interface
    ['{B7C1D9E2-0A41-4C57-8F3B-55D2A6E91C04}']
    function Api: TZendApi;
    /// The global symbol table of the current request.
    function SymbolTable: Pointer;
    /// Runs Body then Cleanup in the current request, ends the request and
    /// starts the next one. Success is False after a bailout or non-zero exit.
    function Run(Body, Cleanup: TZendProc; Data: Pointer): TPhpRunResult;
  end;


implementation

end.
