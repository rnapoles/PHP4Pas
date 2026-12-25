/// Engine functions of the PHP library. No php_embed symbol is used.
unit PhpExt.Engine.Api;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Zend.Api;

type
  TZendApi = record
    { SAPI and request lifecycle }
    SapiStartup: procedure(Module: Pointer); cdecl;
    SapiShutdown: procedure; cdecl;
    ModuleStartup: function(Module, Additional: Pointer; Count: Cardinal): Integer; cdecl;
    ModuleShutdown: procedure; cdecl;
    RequestStartup: function: Integer; cdecl;
    RequestShutdown: procedure(Dummy: Pointer); cdecl;
    TsrmStartup: function: ByteBool; cdecl;          { thread safe builds }
    TsrmShutdown: procedure; cdecl;
    TsrmGetCache: function: Pointer; cdecl;
    SignalStartup: procedure; cdecl;                 { optional }
    Version: function: PAnsiChar; cdecl;
    VersionId: function: Cardinal; cdecl;            { 8.3+ }
    { major * 100 + minor, known before PHP starts; 0 when not recognized }
    VersionNumber: Cardinal;
    { execution }
    InitFileHandle: procedure(Handle: Pointer; FileName: PAnsiChar); cdecl;
    DestroyFileHandle: procedure(Handle: Pointer); cdecl;
    ExecuteScript: function(Handle: Pointer): ByteBool; cdecl;
    ExecuteScriptEx: function(Handle, RetVal: Pointer): ByteBool; cdecl;  { 8.4+ }
    ExecuteSimpleScript: function(Handle, RetVal: Pointer): Integer; cdecl;
    LintScript: function(Handle: Pointer): Integer; cdecl;
    EvalString: function(Code: PAnsiChar; RetVal: Pointer; Name: PAnsiChar): Integer; cdecl;
    EvalStringEx: function(Code: PAnsiChar; RetVal: Pointer; Name: PAnsiChar;
      HandleExceptions: Boolean): Integer; cdecl;
    EvalStringL: function(Code: PAnsiChar; Len: NativeUInt; RetVal: Pointer;
      Name: PAnsiChar): Integer; cdecl;
    EvalStringLEx: function(Code: PAnsiChar; Len: NativeUInt; RetVal: Pointer;
      Name: PAnsiChar; HandleExceptions: Boolean): Integer; cdecl;
    PtrDtor: procedure(Value: Pointer); cdecl;
    Bailout: procedure(FileName: PAnsiChar; Line: Cardinal); cdecl;
    { C runtime setjmp: __sigsetjmp(buf, 0) or __intrinsic_setjmp(buf, nil) }
    SetJmp: function(Buffer: Pointer; Zero: NativeInt): Integer; cdecl;
    { values and settings; see PhpExt.Engine.Values }
    Zend: PhpExt.Zend.Api.TZendApi;       { Alloc and PutString are loaded }
    Config: PhpExt.Zend.Api.TZendConfigApi; { the constant functions }
    HashFind: function(Table: Pointer; Key: PAnsiChar; Len: NativeUInt): Pointer; cdecl;
    NullConstant: procedure(Name: PAnsiChar; Len: NativeUInt;
      Flags, Module: Integer); cdecl;                          { optional }
    AlterIni: function(Name: Pointer; Value: PAnsiChar; Len: NativeUInt;
      ModifyType, Stage: Integer): Integer; cdecl;
    { globals }
    ExecutorGlobals: Pointer;          { non thread safe builds }
    ExecutorGlobalsOffset: PNativeInt; { thread safe; negative from PHP 8.6 }
  end;

/// Loads php8.dll, php8ts.dll or libphp.so. It stays loaded until process exit.
procedure LoadZendApi(const LibraryPath: string; out Api: TZendApi);

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
{$IFDEF MSWINDOWS}
  {$IFNDEF FPC}Winapi.Windows{$ELSE}Windows{$ENDIF},
{$ELSE}
  dl,
{$ENDIF}
  PhpExt.Embed.Contracts,
  PhpExt.Embed.EmbedError;

type
  TLibrary = {$IFDEF MSWINDOWS}HMODULE{$ELSE}Pointer{$ENDIF};

function Find(Module: TLibrary; const Name: AnsiString; ArgBytes: Integer): Pointer;
begin
{$IFDEF MSWINDOWS}
  Result := GetProcAddress(Module, PAnsiChar(Name));
  if Result = nil then { ZEND_FASTCALL exports are decorated }
    Result := GetProcAddress(Module,
      PAnsiChar(Name + '@@' + AnsiString(IntToStr(ArgBytes))));
{$ELSE}
  Result := dlsym(Module, PAnsiChar(Name));
{$ENDIF}
end;

function Need(Module: TLibrary; const Name: AnsiString; ArgBytes: Integer): Pointer;
begin
  Result := Find(Module, Name, ArgBytes);
  if Result = nil then
    raise EPhpEmbed.CreateFmt('PHP library lacks symbol %s', [string(Name)]);
end;

function OpenLibrary(const Path: string): TLibrary;
begin
  { an explicit existing path avoids search-path hijacking }
  if (ExtractFilePath(Path) = '') or not FileExists(Path) then
    raise EPhpEmbed.Create('LibraryPath must name an existing PHP library');
{$IFDEF MSWINDOWS}
  Result := LoadLibrary(PChar(ExpandFileName(Path)));
  if Result = 0 then
{$ELSE}
  Result := dlopen(PAnsiChar(AnsiString(Path)), RTLD_NOW or RTLD_GLOBAL);
  if Result = nil then
{$ENDIF}
    raise EPhpEmbed.Create('Cannot load the PHP library');
end;

procedure LoadSetJmp(var Api: TZendApi; Module: TLibrary);
begin
{$IFDEF MSWINDOWS}
  { the runtime PHP itself uses for longjmp, already loaded by the PHP DLL }
  @Api.SetJmp := Need(GetModuleHandle('vcruntime140.dll'), '__intrinsic_setjmp', 16);
{$ELSE}
  @Api.SetJmp := Need(Module, '__sigsetjmp', 16);
{$ENDIF}
end;

procedure LoadThreadSafety(var Api: TZendApi; Module: TLibrary);
begin
  @Api.TsrmGetCache := Find(Module, 'tsrm_get_ls_cache', 0);
  if not Assigned(Api.TsrmGetCache) then
  begin
    Api.ExecutorGlobals := Need(Module, 'executor_globals', 0);
    Exit;
  end;
  @Api.TsrmStartup := Need(Module, 'php_tsrm_startup', 0);
  @Api.TsrmShutdown := Need(Module, 'tsrm_shutdown', 0);
  Api.ExecutorGlobalsOffset := Need(Module, 'executor_globals_offset', 0);
end;

{ PHP 8.0 - 8.2 export no version function, and get_zend_version answers only
  after startup, when the host module must already have been chosen. Each of
  these releases is recognized by a class entry that it introduced. }
function DetectVersion(const Api: TZendApi; Module: TLibrary): Cardinal;
begin
  if Assigned(Api.VersionId) then
    Result := Api.VersionId() div 100
  else if Find(Module, 'zend_ce_sensitive_parameter_value', 0) <> nil then
    Result := 802
  else if Find(Module, 'zend_ce_fiber', 0) <> nil then
    Result := 801
  else if Find(Module, 'zend_ce_stringable', 0) <> nil then
    Result := 800
  else
    Result := 0;
end;

procedure LoadZendApi(const LibraryPath: string; out Api: TZendApi);
var
  M: TLibrary;
begin
  FillChar(Api, SizeOf(Api), 0);
  M := OpenLibrary(LibraryPath);
  @Api.Version := Need(M, 'get_zend_version', 0);
  @Api.VersionId := Find(M, 'php_version_id', 0);
  @Api.SapiStartup := Need(M, 'sapi_startup', 8);
  @Api.SapiShutdown := Need(M, 'sapi_shutdown', 0);
  @Api.ModuleStartup := Need(M, 'php_module_startup', 24);
  @Api.ModuleShutdown := Need(M, 'php_module_shutdown', 0);
  @Api.RequestStartup := Need(M, 'php_request_startup', 0);
  @Api.RequestShutdown := Need(M, 'php_request_shutdown', 8);
  @Api.SignalStartup := Find(M, 'zend_signal_startup', 0);
  @Api.InitFileHandle := Need(M, 'zend_stream_init_filename', 16);
  @Api.DestroyFileHandle := Need(M, 'zend_destroy_file_handle', 8);
  @Api.ExecuteScript := Need(M, 'php_execute_script', 8);
  @Api.ExecuteScriptEx := Find(M, 'php_execute_script_ex', 16);
  @Api.ExecuteSimpleScript := Need(M, 'php_execute_simple_script', 16);
  @Api.LintScript := Need(M, 'php_lint_script', 8);
  @Api.EvalString := Need(M, 'zend_eval_string', 24);
  @Api.EvalStringEx := Need(M, 'zend_eval_string_ex', 32);
  @Api.EvalStringL := Need(M, 'zend_eval_stringl', 32);
  @Api.EvalStringLEx := Need(M, 'zend_eval_stringl_ex', 40);
  @Api.PtrDtor := Need(M, 'zval_ptr_dtor', 8);
  @Api.Bailout := Need(M, '_zend_bailout', 16);
  @Api.Zend.Alloc := Need(M, '_emalloc', 8);
  @Api.Zend.PutString := Need(M, 'zend_hash_str_update', 32);
  @Api.HashFind := Need(M, 'zend_hash_str_find', 24);
  @Api.NullConstant := Find(M, 'zend_register_null_constant', 32);
  @Api.Config.BoolConstant := Find(M, 'zend_register_bool_constant', 40);
  @Api.Config.LongConstant := Need(M, 'zend_register_long_constant', 40);
  @Api.Config.DoubleConstant := Need(M, 'zend_register_double_constant', 40);
  @Api.Config.StringConstant := Need(M, 'zend_register_stringl_constant', 48);
  @Api.AlterIni := Find(M, 'zend_alter_ini_entry_chars', 40);
  LoadSetJmp(Api, M);
  LoadThreadSafety(Api, M);
  Api.VersionNumber := DetectVersion(Api, M);
end;

end.
