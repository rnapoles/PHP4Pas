unit PhpExt.Embed.Contracts;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};

type
  EPhpEmbed = class(Exception);

  TPhpRunResult = record
    Success: Boolean;          { False after a fatal error or uncaught exception }
    Output: RawByteString;     { everything PHP printed, error messages included }
  end;

  IPhpRuntime = interface
    ['{8A0F4D0E-52C4-4F5B-AE8B-3C1D7C2A9E41}']
    function RunFile(const FileName: string): TPhpRunResult;
    /// Compiles without executing. Success is False on a syntax error.
    function CheckSyntax(const FileName: string): TPhpRunResult;
  end;

implementation

end.
