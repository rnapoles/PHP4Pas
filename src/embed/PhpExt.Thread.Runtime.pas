/// Creates, uses and releases another runtime on the PHP thread.
unit PhpExt.Thread.Runtime;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Contracts, PhpExt.Embed.PhpRuntime, PhpExt.Embed.Context, PhpExt.Embed.ContextRuntime,
  PhpExt.Thread.PhpThread, PhpExt.Thread.BackgroundRuntime;

type
  TPhpRuntimeFactory = function: IPhpRuntime of object;

  TPhpThreadRuntime = class(TInterfacedObject, IPhpRuntime, IPhpBackgroundRuntime,
    IPhpContextRuntime)
  private
    FThread: IPhpThread;
    FInner: IPhpRuntime;
    FFactory: TPhpRuntimeFactory;
    FClosing: Boolean;
    procedure BuildInner;
    procedure ReleaseInner;
    procedure CheckOpen;
    function RunOnThread(const FileName: string; SyntaxOnly: Boolean;
      Context: TPhpRunContext = nil): TPhpRunResult;
  public
    /// Factory is called on Thread.
    constructor Create(const Thread: IPhpThread; Factory: TPhpRuntimeFactory);
    destructor Destroy; override;
    function RunFile(const FileName: string): TPhpRunResult;
    function CheckSyntax(const FileName: string): TPhpRunResult;
    function NativeValues: Boolean;
    function RunFileWith(const FileName: string;
      Context: TPhpRunContext): TPhpRunResult;
    procedure Post(Method: TThreadMethod);
    procedure Close;
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Thread.FileCall, PhpExt.Embed.EmbedError;

constructor TPhpThreadRuntime.Create(const Thread: IPhpThread;
  Factory: TPhpRuntimeFactory);
begin
  inherited Create;
  FThread := Thread;
  FFactory := Factory;
  FThread.Invoke(BuildInner);
end;

destructor TPhpThreadRuntime.Destroy;
begin
  if (FThread <> nil) and not FThread.IsCurrent then
    Close;
  inherited;
end;

procedure TPhpThreadRuntime.BuildInner;
begin
  FInner := FFactory();
end;

procedure TPhpThreadRuntime.ReleaseInner;
begin
  FInner := nil;
end;

{ work queued before Close may still use the runtime from the PHP thread }
procedure TPhpThreadRuntime.CheckOpen;
begin
  if (FThread = nil) or (FClosing and not FThread.IsCurrent) then
    raise EPhpEmbed.Create('The PHP engine is closed');
end;

function TPhpThreadRuntime.RunOnThread(const FileName: string;
  SyntaxOnly: Boolean; Context: TPhpRunContext): TPhpRunResult;
var
  Thread: IPhpThread;
  Call: TPhpFileCall;
begin
  CheckOpen;
  Thread := FThread;
  Call := TPhpFileCall.Create(FInner, FileName, SyntaxOnly, Context);
  try
    Thread.Invoke(Call.Execute);
    Result := Call.Result;
  finally
    Call.Free;
  end;
end;

function TPhpThreadRuntime.RunFile(const FileName: string): TPhpRunResult;
begin
  Result := RunOnThread(FileName, False);
end;

function TPhpThreadRuntime.CheckSyntax(const FileName: string): TPhpRunResult;
begin
  Result := RunOnThread(FileName, True);
end;

function TPhpThreadRuntime.NativeValues: Boolean;
var
  Inner: IPhpContextRuntime;
begin
  Result := Supports(FInner, IPhpContextRuntime, Inner) and Inner.NativeValues;
end;

function TPhpThreadRuntime.RunFileWith(const FileName: string;
  Context: TPhpRunContext): TPhpRunResult;
begin
  Result := RunOnThread(FileName, False, Context);
end;

procedure TPhpThreadRuntime.Post(Method: TThreadMethod);
begin
  CheckOpen;
  FThread.Post(Method);
end;

procedure TPhpThreadRuntime.Close;
var
  Thread: IPhpThread;
begin
  if FThread = nil then
    Exit;
  Thread := FThread;
  if Thread.IsCurrent then
    raise EPhpEmbed.Create('An engine cannot be closed from the PHP thread');
  FClosing := True;
  Thread.Invoke(ReleaseInner);
  FThread := nil;
end;

end.
