/// class PasCounter { __construct(int $start); increment(int $by); value(); }
unit Sample.Counter;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types,
  PhpExt.Core.ArgumentList, PhpExt.Core.PhpObject, PhpExt.Core.ClassRegistry;

procedure DefineCounter(Classes: TClassRegistry);

function CounterConstruct(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
function CounterIncrement(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
function CounterValue(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;

implementation

uses
  PhpExt.Core.SafeMath, PhpExt.Core.Signature,
  PhpExt.Core.ArgumentError, PhpExt.Core.ClassDefinition;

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
  Counter.AddMethod('__construct',
    [Param('start', ptInt).WithDefault(TPhpValue.FromInt(0))], ptNone, CounterConstruct);
  Counter.AddMethod('increment',
    [Param('by', ptInt).WithDefault(TPhpValue.FromInt(1))], ptInt, CounterIncrement);
  Counter.AddMethod('value', [], ptInt, CounterValue);
end;

end.
