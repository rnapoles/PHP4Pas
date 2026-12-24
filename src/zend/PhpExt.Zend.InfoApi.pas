/// phpinfo() output functions of the engine.
unit PhpExt.Zend.InfoApi;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Zend.Abi;

type
  TZendInfoApi = record
    TableStart: procedure; cdecl;
    TableEnd: procedure; cdecl;
    { variadic cells are plain strings, never format strings }
    TableRow: procedure(Columns: Integer); cdecl varargs;
    IniEntries: procedure(Module: PZendModuleEntry); cdecl;
  end;

function LoadZendInfoApi(out Api: TZendInfoApi): Boolean;

implementation

uses
  PhpExt.Zend.Api;

function LoadZendInfoApi(out Api: TZendInfoApi): Boolean;
begin
  @Api.TableStart := ResolveSymbol('php_info_print_table_start', 0);
  @Api.TableEnd := ResolveSymbol('php_info_print_table_end', 0);
  @Api.TableRow := ResolveSymbol('php_info_print_table_row', 8);
  @Api.IniEntries := ResolveSymbol('display_ini_entries', 8);
  Result := Assigned(Api.TableStart) and Assigned(Api.TableEnd) and
    Assigned(Api.TableRow) and Assigned(Api.IniEntries);
end;

end.
