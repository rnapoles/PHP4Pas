unit PhpExt.Embed.Contracts;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Embed.Errors;

type
  TPhpRunResult = record
    Success: Boolean;          { False after a fatal error or uncaught exception }
    Output: RawByteString;     { what the script printed }
    Errors: TPhpErrors;
    { False when the script's limits disable the functions the collector needs;
      PHP then prints its messages into Output }
    ErrorsCollected: Boolean;
    { what PHP sent to the SAPI log (error_log without a file); in process }
    LogMessages: array of RawByteString;
  end;

implementation

end.
