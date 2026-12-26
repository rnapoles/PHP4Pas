/// Signatures of the Pascal code that PHP calls.
unit PhpExt.Core.Callbacks;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Types,
  PhpExt.Core.ArgumentList,
  PhpExt.Core.Properties,
  PhpExt.Core.PhpObject;


type
  TPhpFunction = function(const Args: IArgumentList): TPhpValue;
  TPhpMethod = function(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
  /// Statics gives access to the static properties of the declaring class.
  TPhpStaticMethod = function(const Statics: IPhpProperties;
    const Args: IArgumentList): TPhpValue;
  { Methods of application objects. The object must outlive the engine. }
  TPhpEvent = function(const Args: IArgumentList): TPhpValue of object;
  TPhpStaticEvent = function(const Statics: IPhpProperties;
    const Args: IArgumentList): TPhpValue of object;
  TPhpMethodEvent = function(const Self: IPhpObject;
    const Args: IArgumentList): TPhpValue of object;

implementation

end.
