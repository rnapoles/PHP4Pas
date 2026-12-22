/// class PasCounter { __construct(int $start); increment(int $by); value(); }
unit Sample.Counter;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types, PhpExt.Core.Classes;

procedure DefineCounter(Classes: TClassRegistry);

function CounterConstruct(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
function CounterIncrement(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
function CounterValue(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;

implementation

uses
  PhpExt.Core.SafeMath;

const
  ValueProperty = 'value';

function CounterConstruct(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
begin
  Self.SetInt(ValueProperty, Args.AsInt(0));
  Result := TPhpValue.Null;
end;

function CounterIncrement(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
var
  Next: Int64;
begin
  if not TryAddInt64(Self.GetInt(ValueProperty), Args.AsInt(0), Next) then
    raise EPhpArgument.Create('Integer overflow');
  Self.SetInt(ValueProperty, Next);
  Result := TPhpValue.FromInt(Next);
end;

function CounterValue(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
begin
  Result := TPhpValue.FromInt(Self.GetInt(ValueProperty));
end;

procedure DefineCounter(Classes: TClassRegistry);
var
  Counter: TClassDefinition;
begin
  Counter := Classes.Add('PasCounter');
  Counter.AddProperty(ValueProperty, TPhpValue.FromInt(0));
  Counter.AddMethod('__construct', ['start'], CounterConstruct);
  Counter.AddMethod('increment', ['by'], CounterIncrement);
  Counter.AddMethod('value', [], CounterValue);
end;

end.
