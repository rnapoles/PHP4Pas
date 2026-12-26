library pas_payments;

{ Build: make samples    Test: make test-samples }

{$I ../../../src/PhpExt.inc}

uses
  {$IFDEF UNIX}{$IFDEF PHPZTS}cthreads,{$ENDIF}{$ENDIF}
  PhpExt.Zend.Abi,
  PhpExt.Components.PHPExtension,
  PhpExt.Components.ExtensionEntry,
  PaymentsExtension in 'PaymentsExtension.pas';

var
  GModule: TPaymentsModule = nil;

function CreateExtension: TPHPExtension;
begin
  GModule := TPaymentsModule.Create(nil);
  Result := GModule.Extension;
end;

function get_module: PZendModuleEntry; cdecl;
begin
  Result := GetExtensionModule(CreateExtension, 'pas_payments');
end;

exports
  get_module;

begin
end.
