/// Counts requests to show the module hooks.
unit Sample.Lifecycle;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.BaseModuleLifecycle;

type
  TSampleLifecycle = class(TModuleLifecycle)
  public
    procedure ModuleStartup; override;
    procedure RequestStartup; override;
  end;

/// Requests served by this process (approximate on thread safe servers).
function SampleRequestCount: Int64;

implementation

uses
  Sample.Greet, PhpExt.Zend.Api, PhpExt.Zend.Config;

var
  GRequests: Integer = 0;

procedure TSampleLifecycle.ModuleStartup;
var
  Api: TZendConfigApi;
begin
  if LoadZendConfigApi(Api) then
    UseSettings(CreateSettingsReader(Api));
end;

procedure TSampleLifecycle.RequestStartup;
begin
  {$IFDEF FPC}InterlockedIncrement{$ELSE}AtomicIncrement{$ENDIF}(GRequests);
end;

function SampleRequestCount: Int64;
begin
  Result := GRequests;
end;

end.
