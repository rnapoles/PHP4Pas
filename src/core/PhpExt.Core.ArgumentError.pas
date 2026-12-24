/// PHP sees it as InvalidArgumentException.
unit PhpExt.Core.ArgumentError;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.ExtensionError;


type
  EPhpArgument = class(EPhpExtension);

implementation

end.
