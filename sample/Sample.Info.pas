/// Extra phpinfo() rows of the sample.
unit Sample.Info;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.InfoTable, PhpExt.Core.ModuleInfo;

type
  TSampleInfo = class(TInterfacedObject, IModuleInfo)
  public
    procedure Describe(const Table: IInfoTable);
  end;

implementation

uses
  Sample.Lifecycle;

procedure TSampleInfo.Describe(const Table: IInfoTable);
var
  Count: AnsiString;
begin
  Str(SampleRequestCount, Count);
  Table.Row('Compiler', {$IFDEF FPC}'Free Pascal'{$ELSE}'Delphi'{$ENDIF});
  Table.Row('Requests served', Count);
end;

end.
