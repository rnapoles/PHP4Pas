/// A runtime whose work happens on the PHP thread.
unit PhpExt.Thread.BackgroundRuntime;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.PhpRuntime;

type
  IPhpBackgroundRuntime = interface(IPhpRuntime)
    ['{D4B92F6A-18C5-4E73-AF0D-6B2A9C41E857}']
    /// Queues Method on the PHP thread. RunFile called there runs directly.
    procedure Post(Method: TThreadMethod);
    /// Waits for queued work, then releases the engine on its own thread.
    procedure Close;
  end;

implementation

end.
