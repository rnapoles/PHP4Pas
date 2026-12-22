/// Engine-independent contracts. Extension functions depend only on this unit.
unit PhpExt.Core.Types;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};

const
  MaxStringBytes = 16 * 1024 * 1024;
  MaxArrayItems = 100000;

type
  EPhpExtension = class(Exception);
  EPhpArgument = class(EPhpExtension);

  TInt64Array = array of Int64;

  TPhpValueKind = (pvNull, pvBool, pvInt, pvString, pvIntArray);

  TPhpValue = record
    Kind: TPhpValueKind;
    Int: Int64;
    Str: RawByteString;
    Items: TInt64Array;
    class function Null: TPhpValue; static;
    class function FromBool(Value: Boolean): TPhpValue; static;
    class function FromInt(Value: Int64): TPhpValue; static;
    class function FromString(const Value: RawByteString): TPhpValue; static;
    class function FromIntArray(const Value: TInt64Array): TPhpValue; static;
  end;

  IArgumentList = interface
    ['{5B0B7C52-8B0E-4C55-9D55-0B7A0B0C6A11}']
    function Count: Integer;
    function AsInt(Index: Integer): Int64;
    function AsString(Index: Integer): RawByteString;
    function AsIntArray(Index: Integer): TInt64Array;
  end;

  TPhpFunction = function(const Args: IArgumentList): TPhpValue;

implementation

class function TPhpValue.Null: TPhpValue;
begin
  Result.Kind := pvNull;
  Result.Int := 0;
  Result.Str := '';
  Result.Items := nil;
end;

class function TPhpValue.FromBool(Value: Boolean): TPhpValue;
begin
  Result := Null;
  Result.Kind := pvBool;
  Result.Int := Ord(Value);
end;

class function TPhpValue.FromInt(Value: Int64): TPhpValue;
begin
  Result := Null;
  Result.Kind := pvInt;
  Result.Int := Value;
end;

class function TPhpValue.FromString(const Value: RawByteString): TPhpValue;
begin
  Result := Null;
  Result.Kind := pvString;
  Result.Str := Value;
end;

class function TPhpValue.FromIntArray(const Value: TInt64Array): TPhpValue;
begin
  Result := Null;
  Result.Kind := pvIntArray;
  Result.Items := Value;
end;

end.
