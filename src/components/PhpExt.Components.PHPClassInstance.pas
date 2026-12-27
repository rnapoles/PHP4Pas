/// The PHP object a method was called on. Valid during that call only.
unit PhpExt.Components.PHPClassInstance;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.PhpObject, PhpExt.Components.PHPPropertyValues;

type
  TPHPClassInstance = class(TPHPPropertyValues)
  private
    FObject: IPhpObject;
    FNativeObject: Boolean;
  public
    constructor Create(const AObject: IPhpObject;
      const ADeclared: TClassPropertyArray; ANativeObject: Boolean = False);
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
