unit SignatureTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Core.Types, PhpExt.Core.Signature,
  PhpExt.Core.ExtensionError;

procedure RequiredAfterOptional;
begin
  TPhpSignature.Create('f', [Param('a', ptInt).WithDefault(TPhpValue.FromInt(1)),
    Param('b', ptInt)], ptInt).Free;
end;

procedure WrongDefault;
begin
  TPhpSignature.Create('f', [Param('a', ptInt).WithDefault(
    TPhpValue.FromString('x'))], ptInt).Free;
end;

procedure RejectsOrder;
begin
  CheckRaises(RequiredAfterOptional, EPhpExtension);
end;

procedure RejectsDefaultType;
begin
  CheckRaises(WrongDefault, EPhpExtension);
end;

procedure EscapesStringDefault;
begin
  CheckEquals(RawByteString('''a\''b\\'''), DefaultLiteral(TPhpValue.FromString('a''b\')));
end;

initialization
  Test('signature rejects a required parameter after an optional one', RejectsOrder);
  Test('signature rejects a default of the wrong type', RejectsDefaultType);
  Test('default literal escapes quotes and backslashes', EscapesStringDefault);

end.
