/// Reading INI values from extension functions, engine independent.
unit PhpExt.Core.Settings;

{$I ../PhpExt.inc}

interface

type
  ISettingsReader = interface
    ['{6E0F9A3B-2D5C-4F7A-9B1E-8C4D7A2E5F60}']
    function TryRead(const Name: RawByteString; out Value: RawByteString): Boolean;
  end;

/// PHP quantity such as 64, 16K or 128M. False when malformed or too large.
function TryParseQuantity(const Text: RawByteString; out Value: Int64): Boolean;
/// PHP boolean setting: 1, on, yes, true.
function IniToBool(const Text: RawByteString): Boolean;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};

function TryParseQuantity(const Text: RawByteString; out Value: Int64): Boolean;
var
  Digits: string;
  Factor, Number: Int64;
begin
  Value := 0;
  Digits := Trim(string(Text));
  if Digits = '' then
    Exit(False);
  case Digits[Length(Digits)] of
    'k', 'K': Factor := 1024;
    'm', 'M': Factor := 1024 * 1024;
    'g', 'G': Factor := 1024 * 1024 * 1024;
  else
    Factor := 1;
  end;
  if Factor > 1 then
    SetLength(Digits, Length(Digits) - 1);
  Result := TryStrToInt64(Digits, Number) and
    (Number <= High(Int64) div Factor) and (Number >= Low(Int64) div Factor);
  if Result then
    Value := Number * Factor;
end;

function IniToBool(const Text: RawByteString): Boolean;
var
  Value: string;
  Number: Int64;
begin
  Value := LowerCase(Trim(string(Text)));
  Result := (Value = 'on') or (Value = 'yes') or (Value = 'true') or
    (TryStrToInt64(Value, Number) and (Number <> 0));
end;

end.
