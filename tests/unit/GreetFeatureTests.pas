unit GreetFeatureTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, TestArguments, PhpExt.Core.Types, Sample.Greet, PhpExt.Core.Settings;

procedure Greets;
begin
  CheckEquals(RawByteString('Hello, Ana!'), PasGreet(Args([TPhpValue.FromString('Ana'), TPhpValue.FromBool(False)])).Str);
end;

type
  TFakeSettings = class(TInterfacedObject, ISettingsReader)
    function TryRead(const Name: RawByteString; out Value: RawByteString): Boolean;
  end;

function TFakeSettings.TryRead(const Name: RawByteString;
  out Value: RawByteString): Boolean;
begin
  Result := Name = 'pas_sample.greeting';
  Value := 'Hola';
end;

procedure UsesConfiguredGreeting;
begin
  UseSettings(TFakeSettings.Create);
  try
    CheckEquals(RawByteString('Hola, Ana!'), PasGreet(Args(
      [TPhpValue.FromString('Ana'), TPhpValue.FromBool(False)])).Str);
  finally
    UseSettings(nil);
  end;
end;

initialization
  Test('pas_greet uses the configured greeting', UsesConfiguredGreeting);
  Test('pas_greet greets by name', Greets);

end.
