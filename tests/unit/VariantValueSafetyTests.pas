unit VariantValueSafetyTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.SysUtils, System.Variants{$ELSE}SysUtils, Variants{$ENDIF},
  TestKit, PhpExt.Core.Types, PhpExt.Core.Signature, PhpExt.Core.ArgumentError,
  PhpExt.Components.VariantValues;

procedure ParsesDotDecimalsInACommaLocale;
var
  Saved: Char;
  Parsed: Double;
begin
  Saved := {$IFDEF FPC}DefaultFormatSettings{$ELSE}FormatSettings{$ENDIF}.DecimalSeparator;
  {$IFDEF FPC}DefaultFormatSettings{$ELSE}FormatSettings{$ENDIF}.DecimalSeparator := ',';
  try
    Parsed := ToVariant(TPhpValue.FromString('1.5'), ptFloat);
    Check(Parsed = 1.5, 'locale changed the number');
  finally
    {$IFDEF FPC}DefaultFormatSettings{$ELSE}FormatSettings{$ENDIF}.DecimalSeparator := Saved;
  end;
end;

procedure ConvertHugeFloat;
begin
  ToVariant(TPhpValue.FromFloat(1e300), ptInt);
end;

procedure RejectsFloatOutsideIntegerRange;
begin
  CheckRaises(ConvertHugeFloat, EPhpArgument);
end;

initialization
  Test('a float parameter ignores the locale', ParsesDotDecimalsInACommaLocale);
  Test('an int parameter rejects a float out of range', RejectsFloatOutsideIntegerRange);

end.
