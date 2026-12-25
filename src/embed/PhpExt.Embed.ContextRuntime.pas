/// A runtime that takes settings and values for one run.
unit PhpExt.Embed.ContextRuntime;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Embed.Contracts, PhpExt.Embed.PhpRuntime, PhpExt.Embed.Context;

type
  IPhpContextRuntime = interface(IPhpRuntime)
    ['{3F6C1A8E-9B2D-4C47-A5E1-7D0F4B93C265}']
    /// True when constants and variables are registered with Zend functions.
    function NativeValues: Boolean;
    function RunFileWith(const FileName: string;
      Context: TPhpRunContext): TPhpRunResult;
  end;

implementation

end.
