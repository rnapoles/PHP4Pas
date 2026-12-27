/// Request hooks and the phpinfo() section.
unit PhpExt.Zend.Hooks;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.ModuleLifecycle, PhpExt.Core.ModuleInfo, PhpExt.Zend.Abi,
  PhpExt.Zend.InfoApi;

/// Lifecycle and Info may be nil.
procedure AttachHooks(Entry: PZendModuleEntry; const Api: TZendInfoApi;
  const Lifecycle: IModuleLifecycle; const Info: IModuleInfo);

implementation

uses
  PhpExt.Core.InfoTable, PhpExt.Zend.InfoWriter, PhpExt.Zend.Guard;

var
  GApi: TZendInfoApi;
  GLifecycle: IModuleLifecycle;
  GInfo: IModuleInfo;

{ No Pascal exception may unwind into PHP. }
function RequestStartup(Kind, ModuleNumber: Integer): Integer; cdecl;
begin
  Result := ZendSuccess;
  try
    if GLifecycle <> nil then
      GLifecycle.RequestStartup;
  except
    Result := -1;
  end;
end;

function RequestShutdown(Kind, ModuleNumber: Integer): Integer; cdecl;
begin
  Result := ZendSuccess;
  try
    if GLifecycle <> nil then
      GLifecycle.RequestShutdown;
  except
    Result := -1;
  end;
  EndRequest; { after the hook, which may still use callables }
end;

procedure DescribeModule(const Name, Version: PAnsiChar);
var
  Table: IInfoTable;
begin
  try
    Table := TZendInfoTable.Create(GApi);
    Table.Row(RawByteString(Name) + ' support', 'enabled');
    Table.Row('Version', RawByteString(Version));
    if GInfo <> nil then
      GInfo.Describe(Table);
  except
    { phpinfo() keeps the rows written so far }
  end;
end;

procedure ModuleInfo(Entry: PZendModuleEntry); cdecl;
begin
  GApi.TableStart;
  DescribeModule(Entry.Name, Entry.Version);
  GApi.TableEnd;
  GApi.IniEntries(Entry);
end;

procedure AttachHooks(Entry: PZendModuleEntry; const Api: TZendInfoApi;
  const Lifecycle: IModuleLifecycle; const Info: IModuleInfo);
begin
  GApi := Api;
  GLifecycle := Lifecycle;
  GInfo := Info;
  Entry.RequestStartup := @RequestStartup;
  Entry.RequestShutdown := @RequestShutdown;
  Entry.InfoFunc := @ModuleInfo;
end;

end.
