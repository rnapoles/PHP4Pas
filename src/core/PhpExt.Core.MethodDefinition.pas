unit PhpExt.Core.MethodDefinition;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Signature,
  PhpExt.Core.Callbacks,
  PhpExt.Core.Members;


type
  TMethodDefinition = class
  public
    Signature: TPhpSignature;
    Visibility: TVisibility;
    IsStatic, IsAbstract: Boolean;
    Handler: TPhpMethod;             { instance methods }
    Event: TPhpMethodEvent;          { instance methods of application objects }
    StaticHandler: TPhpStaticMethod; { static methods }
    StaticEvent: TPhpStaticEvent;     { static methods of application objects }
    destructor Destroy; override;
  end;

implementation

destructor TMethodDefinition.Destroy;
begin
  Signature.Free;
  inherited;
end;

end.
