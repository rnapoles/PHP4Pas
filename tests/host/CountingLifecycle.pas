/// Records which module hooks ran.
unit CountingLifecycle;

{$I ../../src/PhpExt.inc}

interface

uses
  PhpExt.Core.BaseModuleLifecycle;

type
  TCountingLifecycle = class(TModuleLifecycle)
  public
    Modules, Starts, Stops: Integer;
    procedure ModuleStartup; override;
    procedure RequestStartup; override;
    procedure RequestShutdown; override;
  end;

implementation

procedure TCountingLifecycle.ModuleStartup;
begin
  Inc(Modules);
end;

procedure TCountingLifecycle.RequestStartup;
begin
  Inc(Starts);
end;

procedure TCountingLifecycle.RequestShutdown;
begin
  Inc(Stops);
end;

end.
