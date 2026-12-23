unit PhpExt.Embed.Contracts;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Embed.Errors;

type
  EPhpEmbed = class(Exception);

  TPhpRunResult = record
    Success: Boolean;          { False after a fatal error or uncaught exception }
    Output: RawByteString;     { what the script printed }
    Errors: TPhpErrors;
    { False when the script's limits disable the functions the collector needs;
      PHP then prints its messages into Output }
    ErrorsCollected: Boolean;
  end;

  IPhpRuntime = interface
    ['{8A0F4D0E-52C4-4F5B-AE8B-3C1D7C2A9E41}']
    function RunFile(const FileName: string): TPhpRunResult;
    /// Compiles without executing. Success is False on a syntax error.
    function CheckSyntax(const FileName: string): TPhpRunResult;
  end;

implementation

end.
