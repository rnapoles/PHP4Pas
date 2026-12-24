/// Runs files with the php_execute_* functions.
unit PhpExt.Engine.Script;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Embed.Contracts, PhpExt.Engine.Base;

type
  TScriptMethod = (smExecuteScript, smExecuteScriptEx, smExecuteSimpleScript);

  TPhpScriptEngine = class(TPhpEngineBase)
  private
    FMethod: TScriptMethod;
    procedure SetMethod(Value: TScriptMethod);
  public
    /// php_execute_script_ex exists from PHP 8.4.
    function Supports(Value: TScriptMethod): Boolean;
    function RunFile(const FileName: string): TPhpRunResult; override;
    property Method: TScriptMethod read FMethod write SetMethod;
  end;

implementation

uses
  PhpExt.Engine.Api, PhpExt.Engine.Values, PhpExt.Embed.Context,
  PhpExt.Embed.EmbedError;

type
  TExecuteCall = record
    Api: TZendApi;
    Method: TScriptMethod;
    Context: TPhpRunContext;
    SymbolTable: Pointer;
    FileName: PAnsiChar;
    Handle: array[0..FileHandleBytes - 1] of Byte;
    ReturnValue: array[0..15] of Byte; { a zval }
  end;
  PExecuteCall = ^TExecuteCall;

procedure Execute(Data: Pointer);
var
  Call: PExecuteCall;
begin
  Call := Data;
  ApplyContext(Call.Api, Call.SymbolTable, Call.Context);
  Call.Api.InitFileHandle(@Call.Handle, Call.FileName);
  case Call.Method of
    smExecuteScript: Call.Api.ExecuteScript(@Call.Handle);
    smExecuteScriptEx: Call.Api.ExecuteScriptEx(@Call.Handle, @Call.ReturnValue);
    smExecuteSimpleScript:
      Call.Api.ExecuteSimpleScript(@Call.Handle, @Call.ReturnValue);
  end;
end;

procedure Release(Data: Pointer);
var
  Call: PExecuteCall;
begin
  Call := Data;
  ReadContext(Call.Api, Call.SymbolTable, Call.Context);
  Call.Api.PtrDtor(@Call.ReturnValue);
  Call.Api.DestroyFileHandle(@Call.Handle);
end;

function TPhpScriptEngine.Supports(Value: TScriptMethod): Boolean;
begin
  Result := (Value <> smExecuteScriptEx) or Assigned(Host.Api.ExecuteScriptEx);
end;

procedure TPhpScriptEngine.SetMethod(Value: TScriptMethod);
begin
  if not Supports(Value) then
    raise EPhpEmbed.Create('php_execute_script_ex requires PHP 8.4');
  FMethod := Value;
end;

function TPhpScriptEngine.RunFile(const FileName: string): TPhpRunResult;
var
  Call: TExecuteCall;
  Path: UTF8String;
begin
  Path := UTF8Encode(FileName);
  FillChar(Call.Handle, SizeOf(Call.Handle), 0);
  FillChar(Call.ReturnValue, SizeOf(Call.ReturnValue), 0); { IS_UNDEF }
  Call.Api := Host.Api;
  Call.Method := FMethod;
  Call.Context := FContext;
  Call.SymbolTable := Host.SymbolTable;
  Call.FileName := PAnsiChar(Path);
  Result := Host.Run(Execute, Release, @Call);
end;

end.
