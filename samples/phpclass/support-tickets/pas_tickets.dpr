library pas_tickets;

{ Build: make samples    Test: make test-samples }

{$I ../../../src/PhpExt.inc}

uses
  {$IFDEF UNIX}{$IFDEF PHPZTS}cthreads,{$ENDIF}{$ENDIF}
  PhpExt.Zend.Abi,
  PhpExt.Components.PHPExtension,
  PhpExt.Components.ExtensionEntry,
  TicketExtension in 'TicketExtension.pas';

var
  GModule: TTicketModule = nil;

function CreateExtension: TPHPExtension;
begin
  GModule := TTicketModule.Create(nil);
  Result := GModule.Extension;
end;

function get_module: PZendModuleEntry; cdecl;
begin
  Result := GetExtensionModule(CreateExtension, 'pas_tickets');
end;

exports
  get_module;

begin
end.
