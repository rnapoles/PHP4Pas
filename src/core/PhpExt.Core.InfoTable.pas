/// A two column phpinfo() table.
unit PhpExt.Core.InfoTable;

{$I ../PhpExt.inc}

interface

type
  IInfoTable = interface
    ['{91C4B7A2-2F3D-4E8B-A0C1-7D5E6F8A9B10}']
    procedure Row(const Name, Value: RawByteString);
  end;

implementation

end.
