unit PhpExt.Core.CallbackAborted;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.ExtensionError;


type
  /// Raised when PHP stopped a callback (exception, exit or fatal error). Let it
  /// propagate: the engine already holds the error.
  EPhpCallbackAborted = class(EPhpExtension);

implementation

end.
