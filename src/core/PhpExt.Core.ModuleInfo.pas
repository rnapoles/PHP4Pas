/// Rows a module adds to its phpinfo() section.
unit PhpExt.Core.ModuleInfo;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.InfoTable;

type
  IModuleInfo = interface
    ['{5A7E9C13-6B2F-4D84-9E37-1C0B8A6F4D52}']
    procedure Describe(const Table: IInfoTable);
  end;

implementation

end.
