/// IPhpThread on a TPhpWorker.
unit PhpExt.Thread.Dedicated;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Thread.PhpThread, PhpExt.Thread.Worker;

type
  TPhpThreadNotify = procedure;

  TDedicatedPhpThread = class(TInterfacedObject, IPhpThread)
  private
    FWorker: TPhpWorker;
    FOnDestroy: TPhpThreadNotify;
  public
    constructor Create(OnDestroy: TPhpThreadNotify);
    destructor Destroy; override;
    procedure Post(Method: TThreadMethod);
    procedure Invoke(Method: TThreadMethod);
    function IsCurrent: Boolean;
  end;

implementation

uses
  PhpExt.Thread.Call;

constructor TDedicatedPhpThread.Create(OnDestroy: TPhpThreadNotify);
begin
  inherited Create;
  FOnDestroy := OnDestroy;
  FWorker := TPhpWorker.Create;
end;

destructor TDedicatedPhpThread.Destroy;
begin
  if Assigned(FOnDestroy) then
    FOnDestroy;
  FWorker.Free;
  inherited;
end;

procedure TDedicatedPhpThread.Post(Method: TThreadMethod);
begin
  FWorker.Post(Method);
end;

procedure TDedicatedPhpThread.Invoke(Method: TThreadMethod);
var
  Call: TPhpThreadCall;
begin
  if IsCurrent then
  begin
    Method();
    Exit;
  end;
  Call := TPhpThreadCall.Create(Method);
  try
    FWorker.Post(Call.Execute);
    Call.Wait;
  finally
    Call.Free;
  end;
end;

function TDedicatedPhpThread.IsCurrent: Boolean;
begin
  Result := TThread.CurrentThread.ThreadID = FWorker.ThreadID;
end;

end.
