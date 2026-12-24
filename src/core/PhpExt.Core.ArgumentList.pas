unit PhpExt.Core.ArgumentList;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Types,
  PhpExt.Core.PhpArray,
  PhpExt.Core.PhpCallable;

type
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


implementation

end.
