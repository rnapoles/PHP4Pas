/// class PasEvents: keeps a PHP event handler and raises events on it.
unit Sample.Events;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types,
  PhpExt.Core.ClassRegistry;

procedure DefineEvents(Classes: TClassRegistry);

implementation

uses
  PhpExt.Core.Signature,
  PhpExt.Core.PhpCallable, PhpExt.Core.ArgumentList, PhpExt.Core.PhpObject, PhpExt.Core.ClassDefinition;

const
  HandlerProperty = 'handler';

function Subscribe(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
begin
  Self.SetCallable(HandlerProperty, Args.AsCallable(0));
  Result := TPhpValue.Null;
end;

function Emit(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
var
  Handler: IPhpCallable;
begin
  Handler := Self.GetCallable(HandlerProperty);
  if Handler = nil then
    Result := TPhpValue.Null
  else
    Result := Handler.Call([Args.Value(0)]);
end;

procedure DefineEvents(Classes: TClassRegistry);
var
  Item: TClassDefinition;
begin
  Item := Classes.Add('PasEvents');
  Item.AddProperty(HandlerProperty, TPhpValue.Null);
  Item.AddMethod('on', [Param('handler', ptCallable)], ptVoid, Subscribe);
  Item.AddMethod('emit', [Param('payload', ptMixed)], ptMixed, Emit);
end;

end.
