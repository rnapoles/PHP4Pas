/// Raises OnModuleInfo for phpinfo().
unit PhpExt.Components.ExtensionInfo;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.InfoTable, PhpExt.Core.ModuleInfo, PhpExt.Components.PHPExtension;

type
  TExtensionInfo = class(TInterfacedObject, IModuleInfo)
  private
    FExtension: TPHPExtension;
  public
    constructor Create(AExtension: TPHPExtension);
    procedure Describe(const Table: IInfoTable);
  end;

implementation

constructor TExtensionInfo.Create(AExtension: TPHPExtension);
begin
  inherited Create;
  FExtension := AExtension;
end;

procedure TExtensionInfo.Describe(const Table: IInfoTable);
begin
  if Assigned(FExtension.OnModuleInfo) then
    FExtension.OnModuleInfo(FExtension, Table);
end;

end.
