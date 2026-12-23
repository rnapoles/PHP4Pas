/// Loads the PHP embed library and resolves the few symbols the host needs.
unit PhpExt.Embed.Loader;

{$I ../PhpExt.inc}

interface

type
  TEmbedApi = record
    Init: function(ArgC: Integer; ArgV: Pointer): Integer; cdecl;
    Shutdown: procedure; cdecl;
    RequestStartup: function: Integer; cdecl;
    RequestShutdown: procedure(Dummy: Pointer); cdecl;
    InitFileHandle: procedure(Handle: Pointer; FileName: PAnsiChar); cdecl;
    ExecuteScript: function(Handle: Pointer): ByteBool; cdecl;
    DestroyFileHandle: procedure(Handle: Pointer); cdecl;
    Module: Pointer; { sapi_module_struct php_embed_module }
  end;

/// The library stays loaded until the process ends.
procedure LoadEmbedApi(const LibraryPath: string; out Api: TEmbedApi);

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
{$IFDEF MSWINDOWS}
  {$IFNDEF FPC}Winapi.Windows{$ELSE}Windows{$ENDIF},
{$ELSE}
  dl,
{$ENDIF}
  PhpExt.Embed.Contracts;

var
  GLibrary: {$IFDEF MSWINDOWS}HMODULE{$ELSE}Pointer{$ENDIF};

function Resolve(const Name: AnsiString; ArgBytes: Integer): Pointer;
{$IFDEF MSWINDOWS}
  function Find(Module: HMODULE): Pointer;
  begin
    Result := nil;
    if Module = 0 then
      Exit;
    Result := GetProcAddress(Module, PAnsiChar(Name));
    if Result = nil then
      Result := GetProcAddress(Module,
        PAnsiChar(Name + '@@' + AnsiString(IntToStr(ArgBytes))));
  end;
begin
  Result := Find(GLibrary);
  if Result = nil then
    Result := Find(GetModuleHandle('php8ts.dll'));
  if Result = nil then
    Result := Find(GetModuleHandle('php8.dll'));
{$ELSE}
begin
  Result := dlsym(GLibrary, PAnsiChar(Name));
{$ENDIF}
  if Result = nil then
    raise EPhpEmbed.CreateFmt('PHP library lacks symbol %s. Official Windows ' +
      'builds do not export the embed SAPI: use the path to php.exe instead',
      [string(Name)]);
end;

procedure LoadEmbedApi(const LibraryPath: string; out Api: TEmbedApi);
begin
  { An explicit existing path avoids library search-path hijacking. }
  if (ExtractFilePath(LibraryPath) = '') or not FileExists(LibraryPath) then
    raise EPhpEmbed.Create('LibraryPath must name an existing PHP embed library');
{$IFDEF MSWINDOWS}
  GLibrary := LoadLibrary(PChar(ExpandFileName(LibraryPath)));
  if GLibrary = 0 then
{$ELSE}
  { RTLD_GLOBAL lets shared PHP extensions see the engine symbols }
  GLibrary := dlopen(PAnsiChar(AnsiString(LibraryPath)), RTLD_NOW or RTLD_GLOBAL);
  if GLibrary = nil then
{$ENDIF}
    raise EPhpEmbed.Create('Cannot load the PHP library');
  @Api.Init := Resolve('php_embed_init', 16);
  @Api.Shutdown := Resolve('php_embed_shutdown', 0);
  @Api.RequestStartup := Resolve('php_request_startup', 0);
  @Api.RequestShutdown := Resolve('php_request_shutdown', 8);
  @Api.InitFileHandle := Resolve('zend_stream_init_filename', 16);
  @Api.ExecuteScript := Resolve('php_execute_script', 8);
  @Api.DestroyFileHandle := Resolve('zend_destroy_file_handle', 8);
  Api.Module := Resolve('php_embed_module', 0);
end;

end.
