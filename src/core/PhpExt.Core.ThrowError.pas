/// Raise to throw a specific PHP exception class.
unit PhpExt.Core.ThrowError;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.ExtensionError;


type
  EPhpThrow = class(EPhpExtension)
  private
    FClassName: RawByteString;
    FCode: Int64;
  public
    /// AClassName names a throwable class of the extension's class registry.
    constructor Create(const AClassName: RawByteString; const AMessage: string;
      ACode: Int64 = 0);
    property PhpClassName: RawByteString read FClassName;
    property Code: Int64 read FCode;
  end;

implementation

constructor EPhpThrow.Create(const AClassName: RawByteString;
  const AMessage: string; ACode: Int64);
begin
  inherited Create(AMessage);
  FClassName := AClassName;
  FCode := ACode;
end;

end.
