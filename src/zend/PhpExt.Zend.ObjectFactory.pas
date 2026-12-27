/// Creates PHP objects with object_init_ex.
unit PhpExt.Zend.ObjectFactory;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Zend.Api;

procedure ConfigureObjectFactory(const Api: TZendApi; const ClassApi: TZendClassApi);

implementation

uses
  PhpExt.Core.ClassDefinition, PhpExt.Core.PhpObject, PhpExt.Core.PhpObjectRef,
  PhpExt.Core.ObjectFactory, PhpExt.Core.ExtensionError,
  PhpExt.Core.CallbackAborted, PhpExt.Zend.Abi, PhpExt.Zend.Guard,
  PhpExt.Zend.Objects, PhpExt.Zend.ZvalHolder;

var
  GApi: TZendApi;
  GClassApi: TZendClassApi;

type
  TZendObjectRef = class(TInterfacedObject, IPhpObjectRef, IZvalHolder)
  private
    FValue: TZval;
    FScope: Pointer;
  public
    destructor Destroy; override;
    function Properties: IPhpObject;
    function Source: PZval;
  end;

  TInitFrame = record
    Target: PZval;
    ClassEntry: Pointer;
    Status: Integer;
  end;
  PInitFrame = ^TInitFrame;

destructor TZendObjectRef.Destroy;
begin
  { after a fatal error the engine reclaims request memory itself }
  if not BailoutPending and ((FValue.TypeInfo and ZvalTypeMask) = IS_OBJECT) then
    GApi.PtrDtor(@FValue);
  inherited;
end;

function TZendObjectRef.Properties: IPhpObject;
begin
  Result := CreatePhpObject(GClassApi, FScope, FValue.Value.Ptr);
end;

function TZendObjectRef.Source: PZval;
begin
  Result := @FValue;
end;

procedure InvokeInit(Data: Pointer);
var
  Frame: PInitFrame;
begin
  Frame := Data;
  Frame.Status := GClassApi.InitObject(Frame.Target, Frame.ClassEntry);
end;

function CreateInstance(Definition: TClassDefinition): IPhpObjectRef;
var
  Instance: TZendObjectRef;
  Frame: TInitFrame;
begin
  if (Definition = nil) or (Definition.Entry = nil) then
    raise EPhpExtension.Create('The class is not registered');
  if BailoutPending then
    raise EPhpCallbackAborted.Create('PHP is unwinding');
  Instance := TZendObjectRef.Create;
  Result := Instance; { releases Instance if anything below raises }
  Instance.FScope := Definition.Entry;
  Frame.Target := @Instance.FValue;
  Frame.ClassEntry := Definition.Entry;
  Frame.Status := -1;
  if not RunGuarded(InvokeInit, @Frame) then
    raise EPhpCallbackAborted.Create('Fatal error while creating an object');
  if Frame.Status <> ZendSuccess then
    raise EPhpExtension.Create('The object could not be created');
end;

procedure ConfigureObjectFactory(const Api: TZendApi; const ClassApi: TZendClassApi);
begin
  GApi := Api;
  GClassApi := ClassApi;
  UseObjectFactory(CreateInstance);
end;

end.
