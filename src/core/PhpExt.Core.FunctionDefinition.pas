unit PhpExt.Core.FunctionDefinition;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Signature,
  PhpExt.Core.Callbacks;


type
  TFunctionDefinition = class
  public
    Signature: TPhpSignature;
    Handler: TPhpFunction;
    Event: TPhpEvent; { used when Handler is nil }
    destructor Destroy; override;
  end;

implementation

destructor TFunctionDefinition.Destroy;
begin
  Signature.Free;
  inherited;
end;

end.
