unit PhpExt.Core.PhpCallable;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Types;


type
  /// A PHP callable. Valid only during the current request: to keep one as an
  /// event handler, store it with IPhpObject.SetCallable, never in Pascal.
  IPhpCallable = interface
    ['{9C1D2E4A-7B35-4D60-A0D9-2F6E5B8C4A17}']
    function Call(const Args: array of TPhpValue): TPhpValue;
  end;

function CallableValue(const Value: IPhpCallable): TPhpValue;
/// Nil when Value holds no callable.
function CallableOf(const Value: TPhpValue): IPhpCallable;

implementation

function CallableValue(const Value: IPhpCallable): TPhpValue;
begin
  Result := TPhpValue.FromReference(pvCallable, Value);
end;

function CallableOf(const Value: TPhpValue): IPhpCallable;
begin
  Result := nil;
  if Value.Kind = pvCallable then
    Result := Value.Ref as IPhpCallable;
end;

end.
