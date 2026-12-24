/// Base class of every framework error.
unit PhpExt.Core.ExtensionError;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};


type
  EPhpExtension = class(Exception);

implementation

end.
