/// PHP sees it as ArgumentCountError, a TypeError.
unit PhpExt.Core.ArgumentCount;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.TypeMismatch;

type
  EPhpArgumentCount = class(EPhpTypeMismatch);

implementation

end.
