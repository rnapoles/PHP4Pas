library pas_journal;

{ Build: make samples    Test: make test-samples }

{$I ../../../src/PhpExt.inc}

uses
  {$IFDEF UNIX}{$IFDEF PHPZTS}cthreads,{$ENDIF}{$ENDIF}
  PhpExt.Zend.Abi,
  PhpExt.Components.PHPExtension,
  PhpExt.Components.ExtensionEntry,
  JournalFile in 'JournalFile.pas',
  JournalExtension in 'JournalExtension.pas';

var
  GModule: TJournalModule = nil;

function CreateExtension: TPHPExtension;
begin
  GModule := TJournalModule.Create(nil);
  Result := GModule.Extension;
end;

function get_module: PZendModuleEntry; cdecl;
begin
  Result := GetExtensionModule(CreateExtension, 'pas_journal');
end;

exports
  get_module;

begin
end.
