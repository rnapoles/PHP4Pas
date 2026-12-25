/// Arguments and result of one file operation sent to the PHP thread.
unit PhpExt.Thread.FileCall;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Embed.Contracts, PhpExt.Embed.PhpRuntime, PhpExt.Embed.Context, PhpExt.Embed.ContextRuntime;

type
  TPhpFileCall = class
  private
    FRuntime: IPhpRuntime;
    FFileName: string;
    FSyntaxOnly: Boolean;
    FContext: TPhpRunContext;
    FResult: TPhpRunResult;
  public
    constructor Create(const Runtime: IPhpRuntime; const FileName: string;
      SyntaxOnly: Boolean; Context: TPhpRunContext = nil);
    procedure Execute;
    property Result: TPhpRunResult read FResult;
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};

constructor TPhpFileCall.Create(const Runtime: IPhpRuntime; const FileName: string;
  SyntaxOnly: Boolean; Context: TPhpRunContext);
begin
  inherited Create;
  FRuntime := Runtime;
  FFileName := FileName;
  FSyntaxOnly := SyntaxOnly;
  FContext := Context;
end;

procedure TPhpFileCall.Execute;
var
  Extended: IPhpContextRuntime;
begin
  try
    if FSyntaxOnly then
      FResult := FRuntime.CheckSyntax(FFileName)
    else if (FContext <> nil) and Supports(FRuntime, IPhpContextRuntime, Extended) then
      FResult := Extended.RunFileWith(FFileName, FContext)
    else
      FResult := FRuntime.RunFile(FFileName);
  finally
    Extended := nil;
    FRuntime := nil; { the last reference must be dropped on this thread }
  end;
end;

end.
