/// A PHP object of a TPHPClass: $this inside OnExecute, or one made by
/// TPHPClass.ProduceInstance. Valid during the current call only.
unit PhpExt.Components.PHPClassInstance;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.PhpObject, PhpExt.Core.PhpObjectRef,
  PhpExt.Components.PHPPropertyValues;

type
  TPHPClassInstance = class(TPHPPropertyValues)
  private
    FObject: IPhpObject;
    FNativeObject: Boolean;
    FReference: IPhpObjectRef; { nil for $this }
  public
    constructor Create(const AObject: IPhpObject;
      const ADeclared: TClassPropertyArray; ANativeObject: Boolean = False);
    constructor CreateProduced(const AReference: IPhpObjectRef;
      const ADeclared: TClassPropertyArray; ANativeObject: Boolean);
    /// The object as a ReturnValue or array item. Only for produced instances.
    function ToVariant: Variant;
    /// Takes ownership of Instance, also when this raises. An instance attached
    /// earlier is released. Its destructor must not call back into PHP.
    procedure AttachNative(Instance: TObject);
    /// The attached object. Raises when closed or not an AClass.
    function Native(AClass: TClass): TObject;
    function HasNative: Boolean;
    procedure ReleaseNative;
    property PhpObject: IPhpObject read FObject;
  end;

implementation

uses
  PhpExt.Core.ExtensionError;

constructor TPHPClassInstance.Create(const AObject: IPhpObject;
  const ADeclared: TClassPropertyArray; ANativeObject: Boolean);
begin
  inherited Create(AObject, ADeclared);
  FObject := AObject;
  FNativeObject := ANativeObject;
end;

constructor TPHPClassInstance.CreateProduced(const AReference: IPhpObjectRef;
  const ADeclared: TClassPropertyArray; ANativeObject: Boolean);
begin
  Create(AReference.Properties, ADeclared, ANativeObject);
  FReference := AReference;
end;

function TPHPClassInstance.ToVariant: Variant;
begin
  if FReference = nil then
    raise EPhpExtension.Create('Only a produced instance can be returned');
  Result := IUnknown(FReference);
end;

procedure TPHPClassInstance.AttachNative(Instance: TObject);
begin
  if not FNativeObject then
  begin
    Instance.Free;
    raise EPhpExtension.Create('TPHPClass.NativeObject is not enabled');
  end;
  FObject.AttachNative(Instance);
end;

function TPHPClassInstance.Native(AClass: TClass): TObject;
begin
  if not HasNative then
    raise EPhpExtension.Create('The native object is closed');
  Result := FObject.Native;
  if not Result.InheritsFrom(AClass) then
    raise EPhpExtension.Create('Unexpected native object');
end;

function TPHPClassInstance.HasNative: Boolean;
begin
  Result := FNativeObject and FObject.HasNative;
end;

procedure TPHPClassInstance.ReleaseNative;
begin
  if FNativeObject then
    FObject.ReleaseNative;
end;

end.
