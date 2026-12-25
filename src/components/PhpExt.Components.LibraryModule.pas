/// Turns TPHPLibrary instances into a host module.
/// Needs the in-process engine, PHP 8.3+ and the PHP83 ... PHP86 define.
unit PhpExt.Components.LibraryModule;

{$I ../PhpExt.inc}

{$IF DEFINED(PHP83) OR DEFINED(PHP84) OR DEFINED(PHP85) OR DEFINED(PHP86)}
  {$DEFINE PHPLIBRARIES}
{$IFEND}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.HostModule;

/// One module holding the functions of all Libraries (a list of TPHPLibrary).
function BuildLibraryModule(Libraries: TList; WithObjects: Boolean): IPhpHostModule;

implementation

uses
  {$IFDEF PHPLIBRARIES}
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.Types, PhpExt.Core.Signature, PhpExt.Embed.HostExtension,
  PhpExt.Components.PhpLibrary, PhpExt.Components.PhpFunction,
  PhpExt.Components.FunctionProxy, PhpExt.Components.ObjectFunctions,
  {$ENDIF}
  PhpExt.Embed.EmbedError;

{$IFDEF PHPLIBRARIES}
var
  GProxies: TComponent = nil; { proxies live as long as PHP may call them }

function BuildLibraryModule(Libraries: TList; WithObjects: Boolean): IPhpHostModule;
var
  Extension: THostExtension;
  Source: TPHPLibrary;
  Target: TPHPFunction;
  Proxy: TFunctionProxy;
  Params: array of TPhpParam;
  L, F, P: Integer;
  Name: string;
begin
  Extension := THostExtension.Create('pas_library');
  Result := Extension;
  if WithObjects then
    AddObjectFunctions(Extension.Definition);
  for L := 0 to Libraries.Count - 1 do
  begin
    Source := TPHPLibrary(Libraries[L]);
    for F := 0 to Source.Functions.Count - 1 do
    begin
      Target := Source.Functions[F];
      if not Assigned(Target.OnExecute) then
        raise EPhpEmbed.CreateFmt('Function %s has no OnExecute', [Target.FunctionName]);
      SetLength(Params, Target.Parameters.Count);
      for P := 0 to High(Params) do
      begin
        Name := Target.Parameters[P].Name;
        if Name = '' then
          Name := 'arg' + IntToStr(P + 1);
        Params[P] := Param(UTF8Encode(Name), ptMixed);
      end;
      Proxy := TFunctionProxy.Create(GProxies, Source, Target);
      Extension.Definition.Functions.AddEvent(UTF8Encode(Target.FunctionName),
        Params, ptMixed, Proxy.Invoke);
    end;
  end;
end;
{$ELSE}
function BuildLibraryModule(Libraries: TList; WithObjects: Boolean): IPhpHostModule;
begin
  raise EPhpEmbed.Create('Libraries and objects need a build with PHP83, PHP84, PHP85 or PHP86');
end;
{$ENDIF}

{$IFDEF PHPLIBRARIES}
initialization
  GProxies := TComponent.Create(nil);

finalization
  GProxies.Free;
{$ENDIF}

end.
