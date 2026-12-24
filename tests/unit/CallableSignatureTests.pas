unit CallableSignatureTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Core.Types, PhpExt.Core.Signature;

procedure RejectsString;
begin
  Check(not Accepts(ptCallable, False, TPhpValue.FromString('x')), 'must reject');
end;

initialization
  Test('callable parameter rejects a plain string value', RejectsString);

end.
