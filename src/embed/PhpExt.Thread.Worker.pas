/// A thread that runs queued methods in order.
unit PhpExt.Thread.Worker;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  {$IFNDEF FPC}System.SyncObjs{$ELSE}SyncObjs{$ENDIF};

type
  TPhpWorker = class(TThread)
  private
    FLock: TCriticalSection;
    FSignal: TEvent;
    FQueue: array of TThreadMethod;
    function Take(out Method: TThreadMethod): Boolean;
  protected
    procedure Execute; override;
  public
    constructor Create;
    /// Finishes the queued work first.
    destructor Destroy; override;
    procedure Post(Method: TThreadMethod);
  end;

implementation

constructor TPhpWorker.Create;
begin
  FLock := TCriticalSection.Create;
  FSignal := TEvent.Create(nil, False, False, '');
  inherited Create(False);
end;

destructor TPhpWorker.Destroy;
begin
  if FSignal <> nil then
  begin
    Terminate;
    FSignal.SetEvent;
    WaitFor;
  end;
  inherited;
  FSignal.Free;
  FLock.Free;
end;

procedure TPhpWorker.Post(Method: TThreadMethod);
begin
  FLock.Enter;
  try
    SetLength(FQueue, Length(FQueue) + 1);
    FQueue[High(FQueue)] := Method;
  finally
    FLock.Leave;
  end;
  FSignal.SetEvent;
end;

function TPhpWorker.Take(out Method: TThreadMethod): Boolean;
var
  I: Integer;
begin
  FLock.Enter;
  try
    Result := Length(FQueue) > 0;
    if Result then
    begin
      Method := FQueue[0];
      for I := 1 to High(FQueue) do
        FQueue[I - 1] := FQueue[I];
      SetLength(FQueue, Length(FQueue) - 1);
    end;
  finally
    FLock.Leave;
  end;
end;

procedure TPhpWorker.Execute;
var
  Method: TThreadMethod;
begin
  repeat
    FSignal.WaitFor(High(Cardinal));
    while Take(Method) do
      try
        Method();
      except
        { queued methods report their own errors }
      end;
  until Terminated;
end;

end.
