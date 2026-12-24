/// IInfoTable on top of the engine.
unit PhpExt.Zend.InfoWriter;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.InfoTable, PhpExt.Zend.InfoApi;

type
  TZendInfoTable = class(TInterfacedObject, IInfoTable)
  private
    FApi: TZendInfoApi;
  public
    constructor Create(const Api: TZendInfoApi);
    procedure Row(const Name, Value: RawByteString);
  end;

implementation

constructor TZendInfoTable.Create(const Api: TZendInfoApi);
begin
  inherited Create;
  FApi := Api;
end;

procedure TZendInfoTable.Row(const Name, Value: RawByteString);
begin
  FApi.TableRow(2, PAnsiChar(Name), PAnsiChar(Value));
end;

end.
