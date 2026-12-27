/// Keeps a PHP callable beyond its request, as careless application code might.
unit CallableKeeper;

{$I ../../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types, PhpExt.Core.ArgumentList, PhpExt.Core.PhpCallable;

type
  TCallableKeeper = class
  private
    FKept: IPhpCallable;
  public
    function Keep(const Args: IArgumentList): TPhpValue;
    function CallKept(const Args: IArgumentList): TPhpValue;
  end;

implementation

function TCallableKeeper.Keep(const Args: IArgumentList): TPhpValue;
begin
  FKept := Args.AsCallable(0);
  Result := TPhpValue.Null;
end;

function TCallableKeeper.CallKept(const Args: IArgumentList): TPhpValue;
begin
  Result := FKept.Call([]);
end;

end.
