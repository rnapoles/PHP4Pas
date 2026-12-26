/// PHP sees it as TypeError. Raised for signatures that report type errors.
unit PhpExt.Core.TypeMismatch;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.ArgumentError;

type
  EPhpTypeMismatch = class(EPhpArgument);

implementation

end.
