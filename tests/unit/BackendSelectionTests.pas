unit BackendSelectionTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Components;

procedure DetectsLibraries;
begin
  Check(IsSharedLibrary('C:/php/php8embed.dll'), 'dll');
  Check(IsSharedLibrary('/usr/lib/libphp.so.8'), 'versioned so');
  Check(not IsSharedLibrary('/usr/bin/php8.3'), 'executable');
  Check(not IsSharedLibrary('php.exe'), 'exe');
end;

initialization
  Test('backend detection tells libraries from executables', DetectsLibraries);

end.
