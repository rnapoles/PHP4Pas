library pas_report;

{ Build: make samples    Test: make test-samples }

{$I ../../../src/PhpExt.inc}

uses
  {$IFDEF UNIX}{$IFDEF PHPZTS}cthreads,{$ENDIF}{$ENDIF}
  PhpExt.Zend.Abi,
  PhpExt.Components.PHPExtension,
  PhpExt.Components.ExtensionEntry,
  ReportExtension in 'ReportExtension.pas';

var
  GModule: TReportModule = nil;

function CreateExtension: TPHPExtension;
begin
  GModule := TReportModule.Create(nil);
  Result := GModule.Extension;
end;

function get_module: PZendModuleEntry; cdecl;
begin
  Result := GetExtensionModule(CreateExtension, 'pas_report');
end;

exports
  get_module;

begin
end.
