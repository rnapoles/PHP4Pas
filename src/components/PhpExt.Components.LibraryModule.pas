/// Turns TPHPLibrary instances into a host module.
/// Needs the in-process engine, PHP 8.0+ and the PHP80 ... PHP86 define.
unit PhpExt.Components.LibraryModule;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.HostModule;

/// One module holding the functions of all Libraries (a list of TPHPLibrary).
function BuildLibraryModule(Libraries: TList; WithObjects: Boolean): IPhpHostModule;

implementation

uses
  {$IFDEF PHPHOSTFUNCTIONS}
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.Types, PhpExt.Core.Signature, PhpExt.Embed.HostExtension,
  PhpExt.Components.PhpLibrary, PhpExt.Components.PhpFunction,
  PhpExt.Components.FunctionProxy, PhpExt.Components.ObjectFunctions,
  PhpExt.Components.DeclaredReturn, PhpExt.Components.ParamSignature,
  {$ENDIF}
  PhpExt.Embed.EmbedError;

{$IFDEF PHPHOSTFUNCTIONS}
var
  GProxies: TComponent = nil; { proxies live as long as PHP may call them }

function BuildLibraryModule(Libraries: TList; WithObjects: Boolean): IPhpHostModule;
var
  Extension: THostExtension;
  Source: TPHPLibrary;
  Target: TPHPFunction;
  Proxy: TFunctionProxy;
  L, F: Integer;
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
      Proxy := TFunctionProxy.Create(GProxies, Source, Target);
      Extension.Definition.Functions.AddEvent(UTF8Encode(Target.FunctionName),
        ParamsSignature(Target.Parameters, Target.StrictTypes),
        DeclaredReturn(Target), Proxy.Invoke, DeclaredReturnNullable(Target));
      Extension.Definition.Functions.Find(UTF8Encode(Target.FunctionName))
        .Signature.TypeErrors := Target.StrictTypes;
    end;
  end;
end;
{$ELSE}
function BuildLibraryModule(Libraries: TList; WithObjects: Boolean): IPhpHostModule;
begin
  raise EPhpEmbed.Create('Libraries and objects need a build with one of PHP80 ... PHP86');
end;
{$ENDIF}

{$IFDEF PHPHOSTFUNCTIONS}
initialization
  GProxies := TComponent.Create(nil);

finalization
  GProxies.Free;
{$ENDIF}

end.
