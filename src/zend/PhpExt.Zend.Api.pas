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
    { address of the engine variable holding InternString; it is set only
      once PHP has started, which for a host is after this record is loaded }
    InternStringVariable: Pointer;
    StdHandlers: Pointer;
    InitObject: function(Target: PZval; ClassEntry: Pointer): Integer; cdecl;
    RegisterClass: function(Template, Parent: Pointer): Pointer; cdecl;
    RegisterInterface: function(Template: Pointer): Pointer; cdecl;
    { variadic in C; always called with exactly one interface }
    ImplementInterface: procedure(Ce: Pointer; Count: Integer; Contract: Pointer); cdecl;
    DeclareProperty: function(Ce: Pointer; Name: PZendString; Value: PZval;
      Access: Integer; DocComment: PZendString; Kind: TZendType): Pointer; cdecl;
    ConstantNull: procedure(Ce: Pointer; Name: PAnsiChar; Len: NativeUInt); cdecl;
    ConstantBool: procedure(Ce: Pointer; Name: PAnsiChar; Len: NativeUInt; Value: Boolean); cdecl;
    ConstantLong: procedure(Ce: Pointer; Name: PAnsiChar; Len: NativeUInt; Value: Int64); cdecl;
    ConstantDouble: procedure(Ce: Pointer; Name: PAnsiChar; Len: NativeUInt; Value: Double); cdecl;
    ConstantString: procedure(Ce: Pointer; Name: PAnsiChar; Len: NativeUInt;
      Value: PAnsiChar; ValueLen: NativeUInt); cdecl;
    UpdateNull: procedure(Scope, Obj: Pointer; Name: PAnsiChar; NameLen: NativeUInt); cdecl;
    UpdateBool: procedure(Scope, Obj: Pointer; Name: PAnsiChar; NameLen: NativeUInt; Value: Int64); cdecl;
    UpdateDouble: procedure(Scope, Obj: Pointer; Name: PAnsiChar; NameLen: NativeUInt; Value: Double); cdecl;
    ReadStatic: function(Scope: Pointer; Name: PAnsiChar; NameLen: NativeUInt; Silent: Boolean): PZval; cdecl;
    StaticNull: function(Scope: Pointer; Name: PAnsiChar; NameLen: NativeUInt): Integer; cdecl;
    StaticBool: function(Scope: Pointer; Name: PAnsiChar; NameLen: NativeUInt; Value: Int64): Integer; cdecl;
    StaticLong: function(Scope: Pointer; Name: PAnsiChar; NameLen: NativeUInt; Value: Int64): Integer; cdecl;
    StaticDouble: function(Scope: Pointer; Name: PAnsiChar; NameLen: NativeUInt; Value: Double): Integer; cdecl;
    StaticString: function(Scope: Pointer; Name: PAnsiChar; NameLen: NativeUInt;
      Value: PAnsiChar; ValueLen: NativeUInt): Integer; cdecl;
    { addresses of the engine's zend_class_entry* variables }
    ExceptionClass, RuntimeClass, InvalidArgumentClass, OverflowClass, LogicClass: PPointer;
    TypeErrorClass, ArgumentCountErrorClass: PPointer;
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
/// nil when the host process does not export Name.
function ResolveSymbol(const Name: AnsiString; ArgBytes: Integer): Pointer;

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
function ResolveSymbol(const Name: AnsiString; ArgBytes: Integer): Pointer;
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
  @Api.Alloc := ResolveSymbol('_emalloc', 8);
  @Api.NewArray := ResolveSymbol('_zend_new_array', 8);
  @Api.PutIndex := ResolveSymbol('zend_hash_index_update', 24);
  @Api.PutString := ResolveSymbol('zend_hash_str_update', 32);
  @Api.CurrentKey := ResolveSymbol('zend_hash_get_current_key_ex', 32);
  @Api.PtrDtor := ResolveSymbol('zval_ptr_dtor', 8);
  @Api.AssignTypedRef := ResolveSymbol('zend_try_assign_typed_ref_zval', 16);
  @Api.HashReset := ResolveSymbol('zend_hash_internal_pointer_reset_ex', 16);
  @Api.HashCurrent := ResolveSymbol('zend_hash_get_current_data_ex', 16);
  @Api.HashNext := ResolveSymbol('zend_hash_move_forward_ex', 16);
  @Api.Throw := ResolveSymbol('zend_throw_exception', 24);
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
  Variable := ResolveSymbol('zend_string_init_interned', 0);
  if Variable = nil then
    Exit(False);
  Api.InternStringVariable := Variable;
  Api.StdHandlers := ResolveSymbol('std_object_handlers', 0);
  @Api.InitObject := ResolveSymbol('object_init_ex', 16);
  @Api.RegisterClass := ResolveSymbol('zend_register_internal_class_ex', 16);
  @Api.RegisterInterface := ResolveSymbol('zend_register_internal_interface', 8);
  @Api.ImplementInterface := ResolveSymbol('zend_class_implements', 24);
  @Api.DeclareProperty := ResolveSymbol('zend_declare_typed_property', 48);
  @Api.ConstantNull := ResolveSymbol('zend_declare_class_constant_null', 24);
  @Api.ConstantBool := ResolveSymbol('zend_declare_class_constant_bool', 32);
  @Api.ConstantLong := ResolveSymbol('zend_declare_class_constant_long', 32);
  @Api.ConstantDouble := ResolveSymbol('zend_declare_class_constant_double', 32);
  @Api.ConstantString := ResolveSymbol('zend_declare_class_constant_stringl', 40);
  @Api.UpdateNull := ResolveSymbol('zend_update_property_null', 32);
  @Api.UpdateBool := ResolveSymbol('zend_update_property_bool', 40);
  @Api.UpdateDouble := ResolveSymbol('zend_update_property_double', 40);
  @Api.ReadStatic := ResolveSymbol('zend_read_static_property', 32);
  @Api.StaticNull := ResolveSymbol('zend_update_static_property_null', 24);
  @Api.StaticBool := ResolveSymbol('zend_update_static_property_bool', 32);
  @Api.StaticLong := ResolveSymbol('zend_update_static_property_long', 32);
  @Api.StaticDouble := ResolveSymbol('zend_update_static_property_double', 32);
  @Api.StaticString := ResolveSymbol('zend_update_static_property_stringl', 40);
  Api.ExceptionClass := ResolveSymbol('zend_ce_exception', 0);
  Api.RuntimeClass := ResolveSymbol('spl_ce_RuntimeException', 0);
  Api.InvalidArgumentClass := ResolveSymbol('spl_ce_InvalidArgumentException', 0);
  Api.OverflowClass := ResolveSymbol('spl_ce_OverflowException', 0);
  Api.LogicClass := ResolveSymbol('spl_ce_LogicException', 0);
  Api.TypeErrorClass := ResolveSymbol('zend_ce_type_error', 0);
  Api.ArgumentCountErrorClass := ResolveSymbol('zend_ce_argument_count_error', 0);
  @Api.UpdateLong := ResolveSymbol('zend_update_property_long', 40);
  @Api.UpdateString := ResolveSymbol('zend_update_property_stringl', 48);
  @Api.ReadProperty := ResolveSymbol('zend_read_property', 48);
  Result := (Api.StdHandlers <> nil) and
    Assigned(Api.InitObject) and
    Assigned(Api.RegisterClass) and
    Assigned(Api.RegisterInterface) and
    Assigned(Api.ImplementInterface) and
    Assigned(Api.DeclareProperty) and
    Assigned(Api.ConstantNull) and
    Assigned(Api.ConstantBool) and
    Assigned(Api.ConstantLong) and
    Assigned(Api.ConstantDouble) and
    Assigned(Api.ConstantString) and
    Assigned(Api.UpdateNull) and
    Assigned(Api.UpdateBool) and
    Assigned(Api.UpdateDouble) and
    Assigned(Api.ReadStatic) and
    Assigned(Api.StaticNull) and
    Assigned(Api.StaticBool) and
    Assigned(Api.StaticLong) and
    Assigned(Api.StaticDouble) and
    Assigned(Api.StaticString) and
    (Api.ExceptionClass <> nil) and
    (Api.RuntimeClass <> nil) and
    (Api.InvalidArgumentClass <> nil) and
    (Api.TypeErrorClass <> nil) and
    (Api.ArgumentCountErrorClass <> nil) and
    (Api.OverflowClass <> nil) and
    (Api.LogicClass <> nil) and
    Assigned(Api.UpdateLong) and Assigned(Api.UpdateString) and
    Assigned(Api.ReadProperty);
end;

function LoadZendConfigApi(out Api: TZendConfigApi): Boolean;
var
  Ini: Boolean;
begin
  @Api.BoolConstant := ResolveSymbol('zend_register_bool_constant', 40);
  @Api.LongConstant := ResolveSymbol('zend_register_long_constant', 40);
  @Api.DoubleConstant := ResolveSymbol('zend_register_double_constant', 40);
  @Api.StringConstant := ResolveSymbol('zend_register_stringl_constant', 48);
  @Api.RegisterIni := ResolveSymbol('zend_register_ini_entries_ex', 24);
  @Api.UnregisterIni := ResolveSymbol('zend_unregister_ini_entries_ex', 16);
  @Api.RegisterIniLegacy := ResolveSymbol('zend_register_ini_entries', 16);
  @Api.UnregisterIniLegacy := ResolveSymbol('zend_unregister_ini_entries', 8);
  @Api.IniString := ResolveSymbol('zend_ini_string', 24);
  Ini := (Assigned(Api.RegisterIni) and Assigned(Api.UnregisterIni)) or
    (Assigned(Api.RegisterIniLegacy) and Assigned(Api.UnregisterIniLegacy));
  Result := Ini and Assigned(Api.BoolConstant) and Assigned(Api.LongConstant) and
    Assigned(Api.DoubleConstant) and Assigned(Api.StringConstant) and
    Assigned(Api.IniString);
end;

end.
