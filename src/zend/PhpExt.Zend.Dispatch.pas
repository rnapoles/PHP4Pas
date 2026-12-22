/// The single C entry point shared by all functions. The called function is
/// identified by the name stored in the call frame, so no stubs or asm are needed.
unit PhpExt.Zend.Dispatch;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Registry, PhpExt.Core.Classes, PhpExt.Zend.Abi, PhpExt.Zend.Api;

/// The registry must outlive the module and must not change after this call.
procedure ConfigureDispatcher(const Api: TZendApi; Registry: TFunctionRegistry);

/// Optional: enables method calls on registered classes.
procedure ConfigureMethods(const Api: TZendClassApi; Classes: TClassRegistry);

procedure PhpDispatch(ExecuteData: PZendExecuteData; ReturnValue: PZval); cdecl;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.Types, PhpExt.Zend.Marshal, PhpExt.Zend.Objects;

var
  GApi: TZendApi;
  GRegistry: TFunctionRegistry;
  GClassApi: TZendClassApi;
  GClasses: TClassRegistry;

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

procedure ConfigureMethods(const Api: TZendClassApi; Classes: TClassRegistry);
begin
  GClassApi := Api;
  GClasses := Classes;
end;

procedure CheckArity(Definition: TFunctionDefinition; const Args: IArgumentList);
begin
  if Args.Count <> Length(Definition.Params) then
    raise EPhpArgument.CreateFmt('%s() expects exactly %d argument(s), %d given',
      [string(Definition.Name), Length(Definition.Params), Args.Count]);
end;

function CallFunction(ExecuteData: PZendExecuteData;
  const Args: IArgumentList): TPhpValue;
var
  Definition: TFunctionDefinition;
begin
  Definition := GRegistry.Find(ZendStringToRaw(ExecuteData.Func.FunctionName));
  if Definition = nil then
    raise EPhpExtension.Create('Unknown function');
  CheckArity(Definition, Args);
  Result := Definition.Handler(Args);
end;

function CallMethod(ExecuteData: PZendExecuteData;
  const Args: IArgumentList): TPhpValue;
var
  Owner: TClassDefinition;
  Method: TMethodDefinition;
begin
  Owner := nil;
  if GClasses <> nil then
    Owner := GClasses.FindByEntry(ExecuteData.Func.Scope);
  if Owner = nil then
    raise EPhpExtension.Create('Unknown class');
  Method := Owner.FindMethod(ZendStringToRaw(ExecuteData.Func.FunctionName));
  if (Method = nil) or ((ExecuteData.This.TypeInfo and ZvalTypeMask) <> IS_OBJECT) then
    raise EPhpExtension.Create('Unknown method');
  CheckArity(Method.Signature, Args);
  Result := Method.Handler(
    CreatePhpObject(GClassApi, Owner.Entry, ExecuteData.This.Value.Ptr), Args);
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
  Args: IArgumentList;
begin
  Result.Value := TPhpValue.Null;
  Result.Error := '';
  try
    Args := CreateArgumentList(GApi, ExecuteData);
    if ExecuteData.Func.Scope = nil then
      Result.Value := CheckResult(CallFunction(ExecuteData, Args))
    else
      Result.Value := CheckResult(CallMethod(ExecuteData, Args));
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
