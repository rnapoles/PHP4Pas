library pas_shipping;

{ Build: make samples    Test: make test-samples }

{$I ../../../src/PhpExt.inc}

uses
  {$IFDEF UNIX}{$IFDEF PHPZTS}cthreads,{$ENDIF}{$ENDIF}
  PhpExt.Zend.Abi,
  PhpExt.Components.PHPExtension,
  PhpExt.Components.ExtensionEntry,
  ShippingExtension in 'ShippingExtension.pas';

var
  GModule: TShippingModule = nil;

function CreateExtension: TPHPExtension;
begin
  GModule := TShippingModule.Create(nil);
  Result := GModule.Extension;
end;

function get_module: PZendModuleEntry; cdecl;
begin
  Result := GetExtensionModule(CreateExtension, 'pas_shipping');
end;

exports
  get_module;

begin
end.
