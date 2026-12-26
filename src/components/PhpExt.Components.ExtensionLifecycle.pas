/// Raises the module and request events of a TPHPExtension.
unit PhpExt.Components.ExtensionLifecycle;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.BaseModuleLifecycle, PhpExt.Components.PHPExtension;

type
  TExtensionLifecycle = class(TModuleLifecycle)
  private
    FExtension: TPHPExtension;
  public
    constructor Create(AExtension: TPHPExtension);
    procedure ModuleStartup; override;
    procedure ModuleShutdown; override;
    procedure RequestStartup; override;
    procedure RequestShutdown; override;
  end;

implementation

constructor TExtensionLifecycle.Create(AExtension: TPHPExtension);
begin
  inherited Create;
  FExtension := AExtension;
end;

procedure TExtensionLifecycle.ModuleStartup;
begin
  if Assigned(FExtension.OnModuleInit) then
    FExtension.OnModuleInit(FExtension);
end;

procedure TExtensionLifecycle.ModuleShutdown;
begin
  if Assigned(FExtension.OnModuleShutdown) then
    FExtension.OnModuleShutdown(FExtension);
end;

procedure TExtensionLifecycle.RequestStartup;
begin
  if Assigned(FExtension.OnRequestInit) then
    FExtension.OnRequestInit(FExtension);
end;

procedure TExtensionLifecycle.RequestShutdown;
begin
  if Assigned(FExtension.OnRequestShutdown) then
    FExtension.OnRequestShutdown(FExtension);
end;

end.
