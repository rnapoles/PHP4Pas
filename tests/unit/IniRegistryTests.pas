unit IniRegistryTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Core.Types, PhpExt.Core.IniRegistry,
  PhpExt.Core.ExtensionError;

procedure AddForeign;
var R: TIniRegistry;
begin
  R := TIniRegistry.Create('mod');
  try
    R.Add('memory_limit', '1', iaAnywhere);
  finally
    R.Free;
  end;
end;

procedure RejectsForeignName;
begin
  CheckRaises(AddForeign, EPhpExtension);
end;

initialization
  Test('a setting outside the module prefix is rejected', RejectsForeignName);

end.
