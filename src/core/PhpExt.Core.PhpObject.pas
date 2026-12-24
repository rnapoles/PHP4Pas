/// The object behind $this.
unit PhpExt.Core.PhpObject;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Types,
  PhpExt.Core.PhpCallable,
  PhpExt.Core.Properties;


type
  IPhpObject = interface(IPhpProperties)
    ['{0C6B8A51-64B3-4C8E-9E0A-5A2B39A0D7F2}']
    /// Takes ownership of Instance, also when this raises. PHP frees it when the
    /// object dies. Its destructor must not call back into PHP.
    procedure AttachNative(Instance: TObject);
    /// The instance stays alive at least until this IPhpObject is released.
    /// Raises when nothing is attached.
    function Native: TObject;
    function HasNative: Boolean;
    procedure ReleaseNative;
    /// Stores an event handler in a property, visible to PHP's garbage collector.
    procedure SetCallable(const Name: RawByteString; const Value: IPhpCallable);
    function GetCallable(const Name: RawByteString): IPhpCallable; { nil if unset }
    /// Raises unless Path is absolute, local and inside open_basedir.
    procedure CheckFileAccess(const Path: RawByteString);
  end;

implementation

end.
