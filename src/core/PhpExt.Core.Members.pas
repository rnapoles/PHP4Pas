/// Records and enumerations describing class members.
unit PhpExt.Core.Members;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Types,
  PhpExt.Core.Signature;


const
  NativeProperty = '__native';

type
  TVisibility = (viPublic, viProtected, viPrivate);
  TClassKind = (ckClass, ckInterface);
  /// PHP's own classes that a Pascal class may extend.
  TBuiltInParent = (bpNone, bpException, bpRuntimeException,
    bpInvalidArgumentException, bpOverflowException, bpLogicException);

  TPropertyDefinition = record
    Name: RawByteString;
    Kind: TPhpType; { ptNone: untyped }
    Nullable, IsStatic: Boolean;
    Visibility: TVisibility;
    Default: TPhpValue;
  end;

  TClassConstantDefinition = record
    Name: RawByteString;
    Value: TPhpValue;
  end;

implementation

end.
