/// The text form of scalar values: '1'/'0' for booleans, '.' for decimals.
unit PhpExt.Embed.ScalarText;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Types;

/// Non-finite floats are spelled INF, -INF and NAN, as in PHP.
function ScalarToText(const Value: TPhpValue): RawByteString;
/// Text that is not a valid number stays a string.
function TextToScalar(Kind: TPhpValueKind; const Text: RawByteString): TPhpValue;

implementation

uses
  {$IFNDEF FPC}System.SysUtils, System.Math{$ELSE}SysUtils, Math{$ENDIF};

function Dot: TFormatSettings;
begin
  FillChar(Result, SizeOf(Result), 0);
  Result.DecimalSeparator := '.';
end;

function FloatText(Value: Double): RawByteString;
begin
  if IsNan(Value) then
    Result := 'NAN'
  else if not IsInfinite(Value) then
    Result := RawByteString(AnsiString(FloatToStr(Value, Dot)))
  else if Value > 0 then
    Result := 'INF'
  else
    Result := '-INF';
end;

function ScalarToText(const Value: TPhpValue): RawByteString;
begin
  case Value.Kind of
    pvBool, pvInt: Result := RawByteString(AnsiString(IntToStr(Value.Int)));
    pvFloat: Result := FloatText(Value.Float);
    pvString: Result := Value.Str;
  else
    Result := '';
  end;
end;

function TextToScalar(Kind: TPhpValueKind; const Text: RawByteString): TPhpValue;
var
  Int: Int64;
  Float: Double;
begin
  Result := TPhpValue.FromString(Text);
  case Kind of
    pvNull: Result := TPhpValue.Null;
    pvBool: Result := TPhpValue.FromBool(Text = '1');
    pvInt:
      if TryStrToInt64(string(Text), Int) then
        Result := TPhpValue.FromInt(Int);
    pvFloat:
      if TryStrToFloat(string(Text), Float, Dot) then
        Result := TPhpValue.FromFloat(Float);
  end;
end;

end.
