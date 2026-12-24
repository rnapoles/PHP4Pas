unit PhpExt.Core.Properties;

{$I ../PhpExt.inc}

interface


type
  /// Typed access to the properties of an object, or to static properties.
  /// Getters raise when the stored value has another type.
  IPhpProperties = interface
    ['{7E0A9C3B-2D84-4A6F-91C5-B3F8E1D20A64}']
    function IsNull(const Name: RawByteString): Boolean;
    function GetBool(const Name: RawByteString): Boolean;
    function GetInt(const Name: RawByteString): Int64;
    function GetFloat(const Name: RawByteString): Double;
    function GetString(const Name: RawByteString): RawByteString;
    procedure SetNull(const Name: RawByteString);
    procedure SetBool(const Name: RawByteString; Value: Boolean);
    procedure SetInt(const Name: RawByteString; Value: Int64);
    procedure SetFloat(const Name: RawByteString; Value: Double);
    procedure SetString(const Name, Value: RawByteString);
  end;

implementation

end.
