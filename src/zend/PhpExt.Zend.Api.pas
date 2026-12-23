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
    PutIndex: function(Table: Pointer; Index: Int64; Value: PZval): PZval; cdecl;
    PutString: function(Table: Pointer; Key: PAnsiChar; Len: NativeUInt; Value: PZval): PZval; cdecl;
    CurrentKey: function(Table: Pointer; var StrKey: PZendString; var IntKey: Int64;
      var Position: Cardinal): Integer; cdecl;
    PtrDtor: procedure(Value: PZval); cdecl;
    AssignTypedRef: function(Ref: PZendReference; Value: PZval): Integer; cdecl;
    HashReset: procedure(Table: Pointer; var Position: Cardinal); cdecl;
    HashCurrent: function(Table: Pointer; var Position: Cardinal): PZval; cdecl;
    HashNext: function(Table: Pointer; var Position: Cardinal): Integer; cdecl;
    Throw: function(ClassEntry: Pointer; Message: PAnsiChar; Code: Int64): Pointer; cdecl;
  end;

  TZendClassApi = record
    InternString: function(Text: PAnsiChar; Len: NativeUInt; Permanent: Boolean): PZendString; cdecl;
    StdHandlers: Pointer;
    RegisterClass: function(Template, Parent: Pointer): Pointer; cdecl;
    DeclareNull: procedure(Ce: Pointer; Name: PAnsiChar; NameLen: NativeUInt; Access: Integer); cdecl;
    DeclareLong: procedure(Ce: Pointer; Name: PAnsiChar; NameLen: NativeUInt; Value: Int64; Access: Integer); cdecl;
    DeclareString: procedure(Ce: Pointer; Name: PAnsiChar; NameLen: NativeUInt;
      Value: PAnsiChar; ValueLen: NativeUInt; Access: Integer); cdecl;
    UpdateLong: procedure(Scope, Obj: Pointer; Name: PAnsiChar; NameLen: NativeUInt; Value: Int64); cdecl;
    UpdateString: procedure(Scope, Obj: Pointer; Name: PAnsiChar; NameLen: NativeUInt;
      Value: PAnsiChar; ValueLen: NativeUInt); cdecl;
    ReadProperty: function(Scope, Obj: Pointer; Name: PAnsiChar; NameLen: NativeUInt;
      Silent: Boolean; Buffer: PZval): PZval; cdecl;
  end;

function LoadZendClassApi(out Api: TZendClassApi): Boolean;

type
  TZendConfigApi = record
    BoolConstant: procedure(Name: PAnsiChar; Len: NativeUInt; Value: Boolean;
      Flags, ModuleNumber: Integer); cdecl;
    LongConstant: procedure(Name: PAnsiChar; Len: NativeUInt; Value: Int64;
      Flags, ModuleNumber: Integer); cdecl;
    DoubleConstant: procedure(Name: PAnsiChar; Len: NativeUInt; Value: Double;
      Flags, ModuleNumber: Integer); cdecl;
    StringConstant: procedure(Name: PAnsiChar; Len: NativeUInt; Value: PAnsiChar;
      ValueLen: NativeUInt; Flags, ModuleNumber: Integer); cdecl;
    RegisterIni: function(Defs: Pointer; ModuleNumber, Kind: Integer): Integer; cdecl;
    UnregisterIni: procedure(ModuleNumber, Kind: Integer); cdecl;
    RegisterIniLegacy: function(Defs: Pointer; ModuleNumber: Integer): Integer; cdecl; { 8.0 }
    UnregisterIniLegacy: procedure(ModuleNumber: Integer); cdecl;                     { 8.0 }
    IniString: function(Name: PAnsiChar; Len: NativeUInt; Original: Integer): PAnsiChar; cdecl;
  end;

function LoadZendConfigApi(out Api: TZendConfigApi): Boolean;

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
  @Api.PutIndex := Resolve('zend_hash_index_update', 24);
  @Api.PutString := Resolve('zend_hash_str_update', 32);
  @Api.CurrentKey := Resolve('zend_hash_get_current_key_ex', 32);
  @Api.PtrDtor := Resolve('zval_ptr_dtor', 8);
  @Api.AssignTypedRef := Resolve('zend_try_assign_typed_ref_zval', 16);
  @Api.HashReset := Resolve('zend_hash_internal_pointer_reset_ex', 16);
  @Api.HashCurrent := Resolve('zend_hash_get_current_data_ex', 16);
  @Api.HashNext := Resolve('zend_hash_move_forward_ex', 16);
  @Api.Throw := Resolve('zend_throw_exception', 24);
  Result := Assigned(Api.Alloc) and Assigned(Api.NewArray) and
    Assigned(Api.PutIndex) and Assigned(Api.PutString) and
    Assigned(Api.CurrentKey) and Assigned(Api.PtrDtor) and
    Assigned(Api.AssignTypedRef) and Assigned(Api.HashReset) and
    Assigned(Api.HashCurrent) and Assigned(Api.HashNext) and Assigned(Api.Throw);
end;

function LoadZendClassApi(out Api: TZendClassApi): Boolean;
var
  Variable: Pointer;
begin
  { zend_string_init_interned is an exported function pointer variable }
  Variable := Resolve('zend_string_init_interned', 0);
  if Variable = nil then
    Exit(False);
  Move(Variable^, Api, SizeOf(Pointer)); { InternString is the first field }
  Api.StdHandlers := Resolve('std_object_handlers', 0);
  @Api.RegisterClass := Resolve('zend_register_internal_class_ex', 16);
  @Api.DeclareNull := Resolve('zend_declare_property_null', 32);
  @Api.DeclareLong := Resolve('zend_declare_property_long', 40);
  @Api.DeclareString := Resolve('zend_declare_property_stringl', 48);
  @Api.UpdateLong := Resolve('zend_update_property_long', 40);
  @Api.UpdateString := Resolve('zend_update_property_stringl', 48);
  @Api.ReadProperty := Resolve('zend_read_property', 48);
  Result := Assigned(Api.InternString) and (Api.StdHandlers <> nil) and
    Assigned(Api.RegisterClass) and Assigned(Api.DeclareNull) and
    Assigned(Api.DeclareLong) and Assigned(Api.DeclareString) and
    Assigned(Api.UpdateLong) and Assigned(Api.UpdateString) and
    Assigned(Api.ReadProperty);
end;

function LoadZendConfigApi(out Api: TZendConfigApi): Boolean;
var
  Ini: Boolean;
begin
  @Api.BoolConstant := Resolve('zend_register_bool_constant', 40);
  @Api.LongConstant := Resolve('zend_register_long_constant', 40);
  @Api.DoubleConstant := Resolve('zend_register_double_constant', 40);
  @Api.StringConstant := Resolve('zend_register_stringl_constant', 48);
  @Api.RegisterIni := Resolve('zend_register_ini_entries_ex', 24);
  @Api.UnregisterIni := Resolve('zend_unregister_ini_entries_ex', 16);
  @Api.RegisterIniLegacy := Resolve('zend_register_ini_entries', 16);
  @Api.UnregisterIniLegacy := Resolve('zend_unregister_ini_entries', 8);
  @Api.IniString := Resolve('zend_ini_string', 24);
  Ini := (Assigned(Api.RegisterIni) and Assigned(Api.UnregisterIni)) or
    (Assigned(Api.RegisterIniLegacy) and Assigned(Api.UnregisterIniLegacy));
  Result := Ini and Assigned(Api.BoolConstant) and Assigned(Api.LongConstant) and
    Assigned(Api.DoubleConstant) and Assigned(Api.StringConstant) and
    Assigned(Api.IniString);
end;

end.
