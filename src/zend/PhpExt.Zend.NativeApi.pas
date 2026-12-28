/// Engine functions for callables, resources and bailout protection.
unit PhpExt.Zend.NativeApi;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Zend.Abi;

type
  TZendNativeApi = record
    { zend_is_callable became an inline wrapper of this function in PHP 8.6 }
    IsCallable: function(Callable: PZval; Obj: Pointer; Flags: Cardinal;
      CallableName, Cache, Error: Pointer): ByteBool; cdecl;
    CallUser: function(Obj, Func, RetVal: PZval; Count: Cardinal; Params: PZval;
      Named: Pointer): Integer; cdecl;
    RegisterDestructors: function(Destructor_, Persistent: Pointer; Name: PAnsiChar;
      ModuleNumber: Integer): Integer; cdecl;
    RegisterResource: function(Instance: Pointer; Kind: Integer): PZendResource; cdecl;
    ListDelete: function(Resource: PZendResource): Integer; cdecl;
    UpdateProperty: procedure(Scope, Obj: Pointer; Name: PAnsiChar; NameLen: NativeUInt;
      Value: PZval); cdecl;
    CheckOpenBasedir: function(Path: PAnsiChar): Integer; cdecl;
    Bailout: procedure(FileName: PAnsiChar; Line: Cardinal); cdecl;
    SetJmp: function(Buffer: Pointer; Zero: NativeInt): Integer; cdecl;
    ExecutorGlobals: Pointer;          { non thread safe builds }
    ExecutorGlobalsOffset: PNativeInt; { thread safe; negative from PHP 8.6 }
    TsrmGetCache: function: Pointer; cdecl;
  end;

function LoadZendNativeApi(out Api: TZendNativeApi): Boolean;

implementation

uses
{$IFDEF MSWINDOWS}
  {$IFNDEF FPC}Winapi.Windows{$ELSE}Windows{$ENDIF},
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};
{$ELSE}
  dl;
{$ENDIF}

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

function ResolveSetJmp: Pointer;
begin
{$IFDEF MSWINDOWS}
  Result := GetProcAddress(GetModuleHandle('vcruntime140.dll'), '__intrinsic_setjmp');
{$ELSE}
  Result := Resolve('__sigsetjmp', 16);
{$ENDIF}
end;

function LoadZendNativeApi(out Api: TZendNativeApi): Boolean;
begin
  Api := Default(TZendNativeApi);
  @Api.IsCallable := Resolve('zend_is_callable_ex', 48);
  @Api.CallUser := Resolve('_call_user_function_impl', 48);
  @Api.RegisterDestructors := Resolve('zend_register_list_destructors_ex', 32);
  @Api.RegisterResource := Resolve('zend_register_resource', 16);
  @Api.ListDelete := Resolve('zend_list_delete', 8);
  @Api.UpdateProperty := Resolve('zend_update_property', 40);
  @Api.CheckOpenBasedir := Resolve('php_check_open_basedir', 8);
  @Api.Bailout := Resolve('_zend_bailout', 16);
  @Api.SetJmp := ResolveSetJmp;
  {$IFDEF PHPZTS}
  Api.ExecutorGlobalsOffset := Resolve('executor_globals_offset', 0);
  @Api.TsrmGetCache := Resolve('tsrm_get_ls_cache', 0);
  Result := (Api.ExecutorGlobalsOffset <> nil) and Assigned(Api.TsrmGetCache);
  {$ELSE}
  Api.ExecutorGlobals := Resolve('executor_globals', 0);
  Result := Api.ExecutorGlobals <> nil;
  {$ENDIF}
  Result := Result and Assigned(Api.IsCallable) and Assigned(Api.CallUser) and
    Assigned(Api.RegisterDestructors) and Assigned(Api.RegisterResource) and
    Assigned(Api.ListDelete) and Assigned(Api.UpdateProperty) and
    Assigned(Api.CheckOpenBasedir) and Assigned(Api.Bailout) and
    Assigned(Api.SetJmp);
end;

end.
