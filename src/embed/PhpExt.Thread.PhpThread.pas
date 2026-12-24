/// The one thread on which background PHP work runs.
unit PhpExt.Thread.PhpThread;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF};

type
  IPhpThread = interface
    ['{5E7A1C83-2B94-4D0F-9A61-7C3E8B5D2F10}']
    /// Queues Method and returns at once. Method must not raise.
    procedure Post(Method: TThreadMethod);
    /// Runs Method after all queued work and waits for it. The main thread
    /// keeps serving Synchronize and Queue while it waits.
    procedure Invoke(Method: TThreadMethod);
    function IsCurrent: Boolean;
  end;

implementation

end.
