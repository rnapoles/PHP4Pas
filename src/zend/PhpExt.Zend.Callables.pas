/// Lets Pascal call PHP callables.
unit PhpExt.Zend.Callables;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Types, PhpExt.Zend.Abi, PhpExt.Zend.Api, PhpExt.Zend.NativeApi,
  PhpExt.Core.PhpCallable;

procedure ConfigureCallables(const Api: TZendApi; const Native: TZendNativeApi);
/// Takes its own reference to the value. Raises when it is not callable.
function CaptureCallable(Source: PZval): TPhpValue;
/// The zval behind a callable created by this unit.
function CallableSource(const Value: IPhpCallable): PZval;

implementation

uses
  PhpExt.Zend.Marshal, PhpExt.Zend.Guard,
  PhpExt.Core.ExtensionError, PhpExt.Core.ArgumentError, PhpExt.Core.CallbackAborted, PhpExt.Zend.ZvalHolder;

const
  MaxCallbackDepth = 64;
  MaxCallbackArgs = 8;

type
  TZendCallable = class(TInterfacedObject, IPhpCallable, IZvalHolder)
  private
    FValue: TZval;
    FRequest: NativeUInt;
  public
    destructor Destroy; override;
    function Call(const Args: array of TPhpValue): TPhpValue;
    function Source: PZval;
    function Alive: Boolean;
  end;

  TCallFrame = record
    Func: PZval;
    RetVal: TZval;
    Params: array[0..MaxCallbackArgs - 1] of TZval;
    Count: Cardinal;
  end;
  PCallFrame = ^TCallFrame;

  TCheckFrame = record
    Value: PZval;
    Callable: Boolean;
  end;
  PCheckFrame = ^TCheckFrame;

var
  GApi: TZendApi;
  GNative: TZendNativeApi;

threadvar
  GDepth: Integer;

procedure InvokeCall(Data: Pointer);
var
  Frame: PCallFrame;
begin
  Frame := Data;
  GNative.CallUser(nil, Frame.Func, @Frame.RetVal, Frame.Count, @Frame.Params[0], nil);
end;

procedure InvokeCheck(Data: Pointer);
var
  Frame: PCheckFrame;
begin
  Frame := Data;
  Frame.Callable := GNative.IsCallable(Frame.Value, nil, 0, nil, nil, nil); { may autoload }
end;

destructor TZendCallable.Destroy;
begin
  { a stale value was released by PHP together with its request }
  if Alive and not BailoutPending then
    GApi.PtrDtor(@FValue);
  inherited;
end;

function TZendCallable.Alive: Boolean;
begin
  Result := FRequest = CurrentRequest;
end;

function TZendCallable.Source: PZval;
begin
  Result := @FValue;
end;

function TZendCallable.Call(const Args: array of TPhpValue): TPhpValue;
var
  Frame: TCallFrame;
  I: Integer;
begin
  if not Alive then
    raise EPhpExtension.Create('The callable belongs to an earlier request');
  if Length(Args) > MaxCallbackArgs then
    raise EPhpExtension.Create('Too many callback arguments');
  if BailoutPending then
    raise EPhpCallbackAborted.Create('PHP is unwinding');
  if GDepth >= MaxCallbackDepth then
    raise EPhpExtension.Create('Callbacks are nested too deeply');
  for I := 0 to High(Args) do
    ValidateValue(Args[I]);

  FillChar(Frame, SizeOf(Frame), 0);
  Frame.Func := @FValue;
  Frame.Count := Length(Args);
  for I := 0 to High(Args) do
    WriteValue(GApi, @Frame.Params[I], Args[I]);

  Inc(GDepth);
  if not RunGuarded(InvokeCall, @Frame) then
  begin
    Dec(GDepth); { the engine reclaims request memory itself }
    raise EPhpCallbackAborted.Create('Fatal error in callback');
  end;
  Dec(GDepth);

  try
    for I := 0 to High(Args) do
      GApi.PtrDtor(@Frame.Params[I]);
    { the engine leaves the result undefined when an exception is pending }
    if (Frame.RetVal.TypeInfo and ZvalTypeMask) = IS_UNDEF then
      raise EPhpCallbackAborted.Create('Exception in callback');
    Result := ZvalToValue(GApi, @Frame.RetVal);
  finally
    GApi.PtrDtor(@Frame.RetVal);
  end;
end;

function CaptureCallable(Source: PZval): TPhpValue;
var
  Check: TCheckFrame;
  Instance: TZendCallable;
begin
  if (Source.TypeInfo and ZvalTypeMask) = IS_REFERENCE then
    Source := @PZendReference(Source.Value.Ptr).Val;
  Check.Value := Source;
  Check.Callable := False;
  if not RunGuarded(InvokeCheck, @Check) then
    raise EPhpCallbackAborted.Create('Fatal error while loading a callable');
  if not Check.Callable then
    raise EPhpArgument.Create('Value is not callable');
  Instance := TZendCallable.Create;
  Instance.FValue := Source^;
  Instance.FRequest := CurrentRequest;
  if (Source.TypeInfo and ZvalRefcountedFlags) <> 0 then
    Inc(PCardinal(Source.Value.Ptr)^);
  Result := CallableValue(Instance);
end;

function CallableSource(const Value: IPhpCallable): PZval;
var
  Holder: IZvalHolder;
begin
  Holder := Value as IZvalHolder;
  if not Holder.Alive then
    raise EPhpExtension.Create('The callable belongs to an earlier request');
  Result := Holder.Source;
end;

procedure ConfigureCallables(const Api: TZendApi; const Native: TZendNativeApi);
begin
  GApi := Api;
  GNative := Native;
  UseCallableReader(CaptureCallable);
end;

end.
