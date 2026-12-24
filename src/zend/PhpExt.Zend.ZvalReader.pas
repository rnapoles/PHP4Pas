/// Strict typed reads of property values.
unit PhpExt.Zend.ZvalReader;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Zend.Abi;


function ZvalDeref(Value: PZval): PZval;
function ZvalIsNull(Value: PZval): Boolean;
function ZvalToBool(Value: PZval): Boolean;
function ZvalToInt(Value: PZval): Int64;
function ZvalToFloat(Value: PZval): Double;
function ZvalToString(Value: PZval): RawByteString;

implementation

uses
  PhpExt.Core.ExtensionError, PhpExt.Zend.Marshal;

function ZvalDeref(Value: PZval): PZval;
begin
  Result := Value;
  if (Result.TypeInfo and ZvalTypeMask) = IS_REFERENCE then
    Result := @PZendReference(Result.Value.Ptr).Val;
end;

function Expect(Value: PZval; Kind: Cardinal): PZval;
begin
  Result := ZvalDeref(Value);
  if (Result.TypeInfo and ZvalTypeMask) <> Kind then
    raise EPhpExtension.Create('Object property has an unexpected type');
end;

function ZvalIsNull(Value: PZval): Boolean;
begin
  Result := (ZvalDeref(Value).TypeInfo and ZvalTypeMask) = IS_NULL;
end;

function ZvalToBool(Value: PZval): Boolean;
var
  Kind: Cardinal;
begin
  Kind := ZvalDeref(Value).TypeInfo and ZvalTypeMask;
  if (Kind <> IS_TRUE) and (Kind <> IS_FALSE) then
    raise EPhpExtension.Create('Object property has an unexpected type');
  Result := Kind = IS_TRUE;
end;

function ZvalToInt(Value: PZval): Int64;
begin
  Result := Expect(Value, IS_LONG).Value.Lval;
end;

function ZvalToFloat(Value: PZval): Double;
begin
  Result := Expect(Value, IS_DOUBLE).Value.Dval;
end;

function ZvalToString(Value: PZval): RawByteString;
begin
  Result := ZendStringToRaw(Expect(Value, IS_STRING).Value.Ptr);
end;

end.
