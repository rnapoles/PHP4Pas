unit ModuleEntryTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  TestKit, PhpExt.Zend.Abi;

procedure MatchesCLayout;
begin
  CheckEquals(168, SizeOf(TZendModuleEntry));
  CheckEquals(16, SizeOf(TZval));
  CheckEquals(32, SizeOf(TZendReference));
  CheckEquals(80, SizeOf(TZendExecuteData));
  CheckEquals(32, SizeOf(TZendArgInfo));
  CheckEquals({$IF DEFINED(PHP86)}56{$ELSEIF DEFINED(PHP84) OR DEFINED(PHP85)}48
    {$ELSE}32{$IFEND}, SizeOf(TZendFunctionEntry));
end;

initialization
  Test('zend structures match the C layout', MatchesCLayout);

end.
