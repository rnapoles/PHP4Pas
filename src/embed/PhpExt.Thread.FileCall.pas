/// Arguments and result of one file operation sent to the PHP thread.
unit PhpExt.Thread.FileCall;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Embed.Contracts, PhpExt.Embed.PhpRuntime;

type
  TPhpFileCall = class
  private
    FRuntime: IPhpRuntime;
    FFileName: string;
    FSyntaxOnly: Boolean;
    FResult: TPhpRunResult;
  public
    constructor Create(const Runtime: IPhpRuntime; const FileName: string;
      SyntaxOnly: Boolean);
    procedure Execute;
    property Result: TPhpRunResult read FResult;
  end;

implementation

constructor TPhpFileCall.Create(const Runtime: IPhpRuntime; const FileName: string;
  SyntaxOnly: Boolean);
begin
  inherited Create;
  FRuntime := Runtime;
  FFileName := FileName;
  FSyntaxOnly := SyntaxOnly;
end;

procedure TPhpFileCall.Execute;
begin
  try
    if FSyntaxOnly then
      FResult := FRuntime.CheckSyntax(FFileName)
    else
      FResult := FRuntime.RunFile(FFileName);
  finally
    FRuntime := nil; { the last reference must be dropped on this thread }
  end;
end;

end.
