library pas_invoice;

{ Build: make samples    Test: make test-samples }

{$I ../../../src/PhpExt.inc}

uses
  {$IFDEF UNIX}{$IFDEF PHPZTS}cthreads,{$ENDIF}{$ENDIF}
  PhpExt.Zend.Abi,
  PhpExt.Components.PHPExtension,
  PhpExt.Components.ExtensionEntry,
  InvoiceExtension in 'InvoiceExtension.pas';

var
  GModule: TInvoiceModule = nil;

function CreateExtension: TPHPExtension;
begin
  GModule := TInvoiceModule.Create(nil);
  Result := GModule.Extension;
end;

function get_module: PZendModuleEntry; cdecl;
begin
  Result := GetExtensionModule(CreateExtension, 'pas_invoice');
end;

exports
  get_module;

begin
end.
