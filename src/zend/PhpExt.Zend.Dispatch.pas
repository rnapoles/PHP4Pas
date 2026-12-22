/// The single C entry point shared by all functions. The called function is
/// identified by the name stored in the call frame, so no stubs or asm are needed.
unit PhpExt.Zend.Dispatch;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Registry, PhpExt.Zend.Abi, PhpExt.Zend.Api;

/// The registry must outlive the module and must not change after this call.
procedure ConfigureDispatcher(const Api: TZendApi; Registry: TFunctionRegistry);

procedure PhpDispatch(ExecuteData: PZendExecuteData; ReturnValue: PZval); cdecl;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.Types, PhpExt.Zend.Marshal;

var
  GApi: TZendApi;
  GRegistry: TFunctionRegistry;

type
  TOutcome = record
    Value: TPhpValue;
    Error: AnsiString;
  end;

procedure ConfigureDispatcher(const Api: TZendApi; Registry: TFunctionRegistry);
begin
  GApi := Api;
  GRegistry := Registry;
end;

function CheckResult(const Value: TPhpValue): TPhpValue;
begin
  if (Length(Value.Str) > MaxStringBytes) or (Length(Value.Items) > MaxArrayItems) then
    raise EPhpExtension.Create('Result exceeds the size limit');
  Result := Value;
end;

{ No Pascal exception may unwind into the C engine. }
function Invoke(ExecuteData: PZendExecuteData): TOutcome;
var
  Definition: TFunctionDefinition;
  Args: IArgumentList;
begin
  Result.Value := TPhpValue.Null;
  Result.Error := '';
  try
    Definition := GRegistry.Find(ZendStringToRaw(ExecuteData.Func.FunctionName));
    if Definition = nil then
      raise EPhpExtension.Create('Unknown function');
    Args := CreateArgumentList(GApi, ExecuteData);
    if Args.Count <> Length(Definition.Params) then
      raise EPhpArgument.CreateFmt('%s() expects exactly %d argument(s), %d given',
        [string(Definition.Name), Length(Definition.Params), Args.Count]);
    Result.Value := CheckResult(Definition.Handler(Args));
  except
    on E: EPhpExtension do
      Result.Error := AnsiString(E.Message);
    on Exception do
      Result.Error := 'Internal extension error'; { do not leak details }
  end;
end;

{ Engine allocations happen after all exception handlers have closed. A fatal
  engine error (memory_limit) longjmps past Pascal cleanup and leaks that call's
  Pascal buffers; the size limits bound the loss. }
procedure PhpDispatch(ExecuteData: PZendExecuteData; ReturnValue: PZval); cdecl;
var
  Outcome: TOutcome;
begin
  Outcome := Invoke(ExecuteData);
  if Outcome.Error <> '' then
    GApi.Throw(nil, PAnsiChar(Outcome.Error), 0)
  else
    WriteValue(GApi, ReturnValue, Outcome.Value);
end;

end.
