/// Engine functions, resolved from the host PHP process when the module loads.
/// Only non-variadic functions are used, so no format string reaches the engine.
unit PhpExt.Zend.Api;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Zend.Abi;

type
  TZendApi = record
    Alloc: function(Size: NativeUInt): Pointer; cdecl;
    NewArray: function(Size: Cardinal): Pointer; cdecl;
    ArrayAddLong: procedure(Value: PZval; Item: Int64); cdecl;
    HashReset: procedure(Table: Pointer; var Position: Cardinal); cdecl;
    HashCurrent: function(Table: Pointer; var Position: Cardinal): PZval; cdecl;
    HashNext: function(Table: Pointer; var Position: Cardinal): Integer; cdecl;
    Throw: function(ClassEntry: Pointer; Message: PAnsiChar; Code: Int64): Pointer; cdecl;
  end;

/// Returns False unless every symbol was found.
function LoadZendApi(out Api: TZendApi): Boolean;

implementation

uses
{$IFDEF MSWINDOWS}
  {$IFNDEF FPC}Winapi.Windows{$ELSE}Windows{$ENDIF},
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};
{$ELSE}
  dl;
{$ENDIF}

{ Windows exports ZEND_FASTCALL (vectorcall) symbols as name@@argbytes.
  On x64, with integer and pointer arguments only, the call matches cdecl. }
function Resolve(const Name: AnsiString; ArgBytes: Integer): Pointer;
{$IFDEF MSWINDOWS}
var
  Host: HMODULE;
begin
  Host := GetModuleHandle({$IFDEF PHPZTS}'php8ts.dll'{$ELSE}'php8.dll'{$ENDIF});
  if Host = 0 then
    Exit(nil);
  Result := GetProcAddress(Host, PAnsiChar(Name));
  if Result = nil then
    Result := GetProcAddress(Host,
      PAnsiChar(Name + '@@' + AnsiString(IntToStr(ArgBytes))));
end;
{$ELSE}
begin
  Result := dlsym(RTLD_DEFAULT, PAnsiChar(Name));
end;
{$ENDIF}

function LoadZendApi(out Api: TZendApi): Boolean;
begin
  @Api.Alloc := Resolve('_emalloc', 8);
  @Api.NewArray := Resolve('_zend_new_array', 8);
  @Api.ArrayAddLong := Resolve('add_next_index_long', 16);
  @Api.HashReset := Resolve('zend_hash_internal_pointer_reset_ex', 16);
  @Api.HashCurrent := Resolve('zend_hash_get_current_data_ex', 16);
  @Api.HashNext := Resolve('zend_hash_move_forward_ex', 16);
  @Api.Throw := Resolve('zend_throw_exception', 24);
  Result := Assigned(Api.Alloc) and Assigned(Api.NewArray) and
    Assigned(Api.ArrayAddLong) and Assigned(Api.HashReset) and
    Assigned(Api.HashCurrent) and Assigned(Api.HashNext) and Assigned(Api.Throw);
end;

end.
