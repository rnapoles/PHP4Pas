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
  PhpExt.Core.Types, PhpExt.Core.Signature, PhpExt.Core.Arguments,
  PhpExt.Zend.Marshal, PhpExt.Zend.Objects, PhpExt.Zend.Guard;

var
  GApi: TZendApi;
  GRegistry: TFunctionRegistry;
  GClassApi: TZendClassApi;
  GClasses: TClassRegistry;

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

type
  TOutcome = record
    Value: TPhpValue;
    Args: IArgumentList;
    Error: AnsiString;
    Aborted: Boolean;
  end;

function Bind(ExecuteData: PZendExecuteData; Signature: TPhpSignature): IArgumentList;
var
  Passed: TPhpValues;
  Present: TPresence;
begin
  ReadArguments(GApi, ExecuteData, Signature, Passed, Present);
  Result := BindArguments(Signature, Passed, Present);
end;

{ The declared return type is visible through reflection, so enforce it. }
function CheckReturn(Signature: TPhpSignature; const Value: TPhpValue): TPhpValue;
begin
  ValidateValue(Value);
  Result := Value;
  if (Signature.Returns = ptVoid) and (Value.Kind <> pvNull) then
    raise EPhpExtension.Create('A void function returned a value');
  if not Accepts(Signature.Returns, Signature.ReturnNullable, Value) then
    raise EPhpExtension.Create('Function returned an unexpected type');
  { a float return type must produce a float zval }
  if (Signature.Returns = ptFloat) and (Value.Kind = pvInt) then
    Result := TPhpValue.FromFloat(Value.Int);
end;

procedure CheckReferences(const Args: IArgumentList);
var
  I: Integer;
  Value: TPhpValue;
begin
  for I := 0 to Args.Count - 1 do
    if Args.TryGetRef(I, Value) then
      ValidateValue(Value);
end;

procedure CallFunction(ExecuteData: PZendExecuteData; var Outcome: TOutcome);
var
  Definition: TFunctionDefinition;
begin
  Definition := GRegistry.Find(ZendStringToRaw(ExecuteData.Func.FunctionName));
  if Definition = nil then
    raise EPhpExtension.Create('Unknown function');
  Outcome.Args := Bind(ExecuteData, Definition.Signature);
  Outcome.Value := CheckReturn(Definition.Signature, Definition.Handler(Outcome.Args));
end;

procedure CallMethod(ExecuteData: PZendExecuteData; var Outcome: TOutcome);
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
  Outcome.Args := Bind(ExecuteData, Method.Signature);
  Outcome.Value := CheckReturn(Method.Signature, Method.Handler(
    CreatePhpObject(GClassApi, Owner.Entry, ExecuteData.This.Value.Ptr),
    Outcome.Args));
end;

{ No Pascal exception may unwind into the C engine. }
function Invoke(ExecuteData: PZendExecuteData): TOutcome;
begin
  Result.Value := TPhpValue.Null;
  Result.Args := nil;
  Result.Error := '';
  Result.Aborted := False;
  try
    if ExecuteData.Func.Scope = nil then
      CallFunction(ExecuteData, Result)
    else
      CallMethod(ExecuteData, Result);
    CheckReferences(Result.Args);
  except
    on EPhpCallbackAborted do
      Result.Aborted := True;
    on E: EPhpExtension do
      Result.Error := AnsiString(E.Message);
    on Exception do
      Result.Error := 'Internal extension error'; { do not leak details }
  end;
end;

{ Engine allocations happen after all exception handlers have closed. A fatal
  engine error (memory_limit) longjmps past Pascal cleanup and leaks that call's
  Pascal buffers; the size limits bound the loss. }
{ holds every managed local of a call }
procedure RunCall(ExecuteData: PZendExecuteData; ReturnValue: PZval);
var
  Outcome: TOutcome;
begin
  Outcome := Invoke(ExecuteData);
  if BailoutPending or Outcome.Aborted then
    Exit; { PHP already holds the error }
  if Outcome.Error <> '' then
    GApi.Throw(nil, PAnsiChar(Outcome.Error), 0)
  else
  begin
    WriteReferences(GApi, ExecuteData, Outcome.Args);
    WriteValue(GApi, ReturnValue, Outcome.Value);
  end;
end;

{ No managed locals here: resuming a fatal error must not skip Pascal cleanup. }
procedure PhpDispatch(ExecuteData: PZendExecuteData; ReturnValue: PZval); cdecl;
begin
  RunCall(ExecuteData, ReturnValue);
  if BailoutPending then
    ResumeBailout;
end;

end.
