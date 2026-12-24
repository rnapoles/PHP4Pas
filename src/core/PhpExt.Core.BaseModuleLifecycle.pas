/// No-op hooks; override only what you need.
unit PhpExt.Core.BaseModuleLifecycle;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.ModuleLifecycle;

type
  TModuleLifecycle = class(TInterfacedObject, IModuleLifecycle)
  public
    procedure ModuleStartup; virtual;
    procedure ModuleShutdown; virtual;
    procedure RequestStartup; virtual;
    procedure RequestShutdown; virtual;
  end;

implementation

procedure TModuleLifecycle.ModuleStartup;
begin
end;

procedure TModuleLifecycle.ModuleShutdown;
begin
end;

procedure TModuleLifecycle.RequestStartup;
begin
end;

procedure TModuleLifecycle.RequestShutdown;
begin
end;

end.
