/// What a module declares.
unit ModuleDefinitionTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Core.ModuleDefinition, PhpExt.Core.ExtensionError;

procedure CreateBadName;
begin
  TModuleDefinition.Create('a b', '1').Free;
end;

procedure RejectsBadName;
begin
  CheckRaises(CreateBadName, EPhpExtension);
end;

initialization
  Test('module definition rejects an invalid name', RejectsBadName);

end.
