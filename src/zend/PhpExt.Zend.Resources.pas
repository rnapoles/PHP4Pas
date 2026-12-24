/// Ties Pascal instances to PHP resources, so the engine's reference counting
/// decides when they are freed. Anything left over dies at request shutdown.
unit PhpExt.Zend.Resources;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Zend.Abi, PhpExt.Zend.NativeApi;

procedure ConfigureResources(const Api: TZendNativeApi);
/// Call during module startup.
procedure RegisterResourceType(ModuleNumber: Integer);
function NativeApi: TZendNativeApi;
function NativeKind: Integer;

implementation

uses
  PhpExt.Core.Types,
  PhpExt.Core.ExtensionError;

var
  GApi: TZendNativeApi;
  GKind: Integer = -1;

procedure DestroyNative(Resource: PZendResource); cdecl;
var
  Instance: TObject;
begin
  Instance := TObject(Resource.Ptr);
  Resource.Ptr := nil;
  try
    Instance.Free;
  except
    { nothing may unwind into the engine }
  end;
end;

procedure ConfigureResources(const Api: TZendNativeApi);
begin
  GApi := Api;
end;

procedure RegisterResourceType(ModuleNumber: Integer);
begin
  GKind := GApi.RegisterDestructors(@DestroyNative, nil, 'pas native object', ModuleNumber);
  if GKind < 0 then
    raise EPhpExtension.Create('Cannot register the resource type');
end;

function NativeApi: TZendNativeApi;
begin
  Result := GApi;
end;

function NativeKind: Integer;
begin
  Result := GKind;
end;

end.
