/// The process-wide PHP thread. PHP has to start, run and stop on one thread,
/// so all background engines share it.
unit PhpExt.Thread.Shared;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Thread.PhpThread;

/// Call from the thread that manages the engines, normally the main thread.
function AcquirePhpThread: IPhpThread;

implementation

uses
  PhpExt.Thread.Dedicated;

var
  GThread: Pointer = nil; { weak reference }

procedure Forget;
begin
  GThread := nil;
end;

function AcquirePhpThread: IPhpThread;
begin
  if GThread <> nil then
    Exit(IPhpThread(GThread));
  Result := TDedicatedPhpThread.Create(Forget);
  GThread := Pointer(Result);
end;

end.
