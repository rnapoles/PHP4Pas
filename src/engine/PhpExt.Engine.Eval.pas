/// Runs files with the zend_eval_string* functions.
unit PhpExt.Engine.Eval;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Embed.Contracts, PhpExt.Engine.Base;

type
  TEvalMethod = (evString, evStringEx, evStringL, evStringLEx);

  TPhpEvalEngine = class(TPhpEngineBase)
  private
    FMethod: TEvalMethod;
  public
    function RunFile(const FileName: string): TPhpRunResult; override;
    property Method: TEvalMethod read FMethod write FMethod;
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Engine.Api, PhpExt.Engine.Source, PhpExt.Engine.Values,
  PhpExt.Embed.Context,
  PhpExt.Embed.EmbedError;

type
  TEvalCall = record
    Api: TZendApi;
    Method: TEvalMethod;
    Context: TPhpRunContext;
    SymbolTable: Pointer;
    Code, Name: PAnsiChar;
    Len: NativeUInt;
  end;
  PEvalCall = ^TEvalCall;

procedure Evaluate(Data: Pointer);
var
  Call: PEvalCall;
begin
  Call := Data;
  ApplyContext(Call.Api, Call.SymbolTable, Call.Context);
  case Call.Method of
    evString: Call.Api.EvalString(Call.Code, nil, Call.Name);
    evStringEx: Call.Api.EvalStringEx(Call.Code, nil, Call.Name, True);
    evStringL: Call.Api.EvalStringL(Call.Code, Call.Len, nil, Call.Name);
  else
    Call.Api.EvalStringLEx(Call.Code, Call.Len, nil, Call.Name, True);
  end;
  { the return status is FAILURE for exit(0) too: the host checks exit_status }
  { The non _ex functions leave an uncaught exception pending. An empty _ex
    evaluation runs nothing in that state and then reports the exception. }
  if Call.Method in [evString, evStringL] then
    Call.Api.EvalStringEx('', nil, Call.Name, True);
end;

procedure Collect(Data: Pointer);
var
  Call: PEvalCall;
begin
  Call := Data;
  ReadContext(Call.Api, Call.SymbolTable, Call.Context);
end;

function ReadBytes(const FileName: string): RawByteString;
var
  Stream: TFileStream;
begin
  Stream := TFileStream.Create(FileName, fmOpenRead or fmShareDenyWrite);
  try
    if Stream.Size > 8 * 1024 * 1024 then
      raise EPhpEmbed.Create('Script is too large');
    Result := '';
    SetLength(Result, Integer(Stream.Size));
    if Stream.Size > 0 then
      Stream.ReadBuffer(Result[1], Length(Result));
  finally
    Stream.Free;
  end;
end;

function TPhpEvalEngine.RunFile(const FileName: string): TPhpRunResult;
var
  Call: TEvalCall;
  Code: RawByteString;
  Name: UTF8String;
begin
  Code := ToEvalSource(ReadBytes(FileName));
  if (FMethod in [evString, evStringEx]) and (Pos(RawByteString(#0), Code) > 0) then
    raise EPhpEmbed.Create('This eval method cannot take NUL bytes');
  Name := UTF8Encode(FileName);
  Call.Api := Host.Api;
  Call.Method := FMethod;
  Call.Context := FContext;
  Call.SymbolTable := Host.SymbolTable;
  Call.Code := PAnsiChar(Code);
  Call.Len := Length(Code);
  Call.Name := PAnsiChar(Name);
  Result := Host.Run(Evaluate, Collect, @Call);
end;

end.
