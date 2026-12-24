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
  end;

implementation

end.
