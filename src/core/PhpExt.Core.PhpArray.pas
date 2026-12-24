unit PhpExt.Core.PhpArray;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Types;


type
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

function ArrayValue(const Value: IPhpArray): TPhpValue;
/// Nil when Value holds no array.
function ArrayOf(const Value: TPhpValue): IPhpArray;

implementation

function ArrayValue(const Value: IPhpArray): TPhpValue;
begin
  Result := TPhpValue.FromReference(pvArray, Value);
end;

function ArrayOf(const Value: TPhpValue): IPhpArray;
begin
  Result := nil;
  if Value.Kind = pvArray then
    Result := Value.Ref as IPhpArray;
end;

end.
