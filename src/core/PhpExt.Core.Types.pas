/// Engine-independent values and contracts.
unit PhpExt.Core.Types;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};

const
  MaxStringBytes = 16 * 1024 * 1024;
  MaxArrayItems = 100000;  { total items of one value, nested ones included }
  MaxArrayDepth = 32;

type
  EPhpExtension = class(Exception);
  EPhpArgument = class(EPhpExtension);

  TPhpValueKind = (pvNull, pvBool, pvInt, pvFloat, pvString, pvArray, pvCallable);

  IPhpArray = interface;
  IPhpCallable = interface;

  /// Raised when PHP stopped a callback (exception, exit or fatal error). Let it
  /// propagate: the engine already holds the error.
  EPhpCallbackAborted = class(EPhpExtension);

  TPhpValue = record
    Kind: TPhpValueKind;
    Int: Int64;            { also holds booleans }
    Float: Double;
    Str: RawByteString;
    Arr: IPhpArray;
    Callable: IPhpCallable;
    class function Null: TPhpValue; static;
    class function FromBool(Value: Boolean): TPhpValue; static;
    class function FromInt(Value: Int64): TPhpValue; static;
    class function FromFloat(Value: Double): TPhpValue; static;
    class function FromString(const Value: RawByteString): TPhpValue; static;
    class function FromArray(const Value: IPhpArray): TPhpValue; static;
    class function FromCallable(const Value: IPhpCallable): TPhpValue; static;
  end;

  /// A PHP callable. Valid only during the current request: to keep one as an
  /// event handler, store it with IPhpObject.SetCallable, never in Pascal.
  IPhpCallable = interface
    ['{9C1D2E4A-7B35-4D60-A0D9-2F6E5B8C4A17}']
    function Call(const Args: array of TPhpValue): TPhpValue;
  end;

  TPhpKey = record
    IsString: Boolean;
    Int: Int64;
    Str: RawByteString;
  end;

  /// Ordered map with PHP key rules.
  IPhpArray = interface
    ['{3F4A4E21-6C52-4E0B-9A38-6D4D4E7B2C11}']
    function Count: Integer;
    function Key(Index: Integer): TPhpKey;
    function Value(Index: Integer): TPhpValue;
    procedure Append(const Item: TPhpValue);
    procedure PutInt(AKey: Int64; const Item: TPhpValue);
    procedure PutStr(const AKey: RawByteString; const Item: TPhpValue);
    function TryGet(const AKey: RawByteString; out Item: TPhpValue): Boolean;
  end;

  /// Validated arguments of one call. Indexes are zero based.
  IArgumentList = interface
    ['{5B0B7C52-8B0E-4C55-9D55-0B7A0B0C6A11}']
    function Count: Integer;
    function Supplied(Index: Integer): Boolean;
    function Value(Index: Integer): TPhpValue;
    function IsNull(Index: Integer): Boolean;
    function AsBool(Index: Integer): Boolean;
    function AsInt(Index: Integer): Int64;
    function AsFloat(Index: Integer): Double;
    function AsString(Index: Integer): RawByteString;
    function AsArray(Index: Integer): IPhpArray;
    function AsCallable(Index: Integer): IPhpCallable;
    /// Assigns a new value to a by-reference parameter.
    procedure SetRef(Index: Integer; const NewValue: TPhpValue);
    function TryGetRef(Index: Integer; out NewValue: TPhpValue): Boolean;
  end;

  TPhpFunction = function(const Args: IArgumentList): TPhpValue;

implementation

class function TPhpValue.Null: TPhpValue;
begin
  Result.Kind := pvNull;
  Result.Int := 0;
  Result.Float := 0;
  Result.Str := '';
  Result.Arr := nil;
  Result.Callable := nil;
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

class function TPhpValue.FromFloat(Value: Double): TPhpValue;
begin
  Result := Null;
  Result.Kind := pvFloat;
  Result.Float := Value;
end;

class function TPhpValue.FromString(const Value: RawByteString): TPhpValue;
begin
  Result := Null;
  Result.Kind := pvString;
  Result.Str := Value;
end;

class function TPhpValue.FromArray(const Value: IPhpArray): TPhpValue;
begin
  Result := Null;
  Result.Kind := pvArray;
  Result.Arr := Value;
end;

class function TPhpValue.FromCallable(const Value: IPhpCallable): TPhpValue;
begin
  Result := Null;
  Result.Kind := pvCallable;
  Result.Callable := Value;
end;

end.
