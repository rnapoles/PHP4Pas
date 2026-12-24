/// A method run on another thread while the caller waits for it.
unit PhpExt.Thread.Call;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  {$IFNDEF FPC}System.SyncObjs{$ELSE}SyncObjs{$ENDIF};

type
  TPhpThreadCall = class
  private
    FMethod: TThreadMethod;
    FDone: TEvent;
    FError: TObject;
  public
    constructor Create(Method: TThreadMethod);
    destructor Destroy; override;
    /// Called on the executing thread.
    procedure Execute;
    /// Called on the waiting thread; raises what Method raised.
    procedure Wait;
  end;

implementation

constructor TPhpThreadCall.Create(Method: TThreadMethod);
begin
  inherited Create;
  FMethod := Method;
  FDone := TEvent.Create(nil, True, False, '');
end;

destructor TPhpThreadCall.Destroy;
begin
  FDone.Free;
  inherited;
end;

procedure TPhpThreadCall.Execute;
begin
  try
    FMethod();
  except
    FError := TObject(AcquireExceptionObject);
  end;
  FDone.SetEvent;
end;

procedure TPhpThreadCall.Wait;
var
  Error: TObject;
begin
  if TThread.CurrentThread.ThreadID = MainThreadID then
    { a host function may Synchronize with us: blocking would deadlock }
    while FDone.WaitFor(0) <> wrSignaled do
      CheckSynchronize(5)
  else
    FDone.WaitFor(High(Cardinal));
  Error := FError;
  FError := nil;
  if Error <> nil then
    raise Error;
end;

end.
