library pas_metrics;

{ Build: make samples    Test: make test-samples }

{$I ../../../src/PhpExt.inc}

uses
  {$IFDEF UNIX}{$IFDEF PHPZTS}cthreads,{$ENDIF}{$ENDIF}
  PhpExt.Zend.Abi,
  PhpExt.Components.PHPExtension,
  PhpExt.Components.ExtensionEntry,
  MetricsExtension in 'MetricsExtension.pas';

var
  GModule: TMetricsModule = nil;

function CreateExtension: TPHPExtension;
begin
  GModule := TMetricsModule.Create(nil);
  Result := GModule.Extension;
end;

function get_module: PZendModuleEntry; cdecl;
begin
  Result := GetExtensionModule(CreateExtension, 'pas_metrics');
end;

exports
  get_module;

begin
end.
