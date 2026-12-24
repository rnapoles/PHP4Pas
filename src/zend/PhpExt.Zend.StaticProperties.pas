/// Static properties of one class.
unit PhpExt.Zend.StaticProperties;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Properties,
  PhpExt.Zend.Api;


function CreateStaticProperties(const Api: TZendClassApi; Scope: Pointer): IPhpProperties;

implementation

uses
  PhpExt.Core.Types, PhpExt.Core.ExtensionError, PhpExt.Zend.Abi,
  PhpExt.Zend.Marshal, PhpExt.Zend.ZvalReader;

type
  TStaticProperties = class(TInterfacedObject, IPhpProperties)
  private
    FApi: TZendClassApi;
    FScope: Pointer;
    function Fetch(const Name: RawByteString): PZval;
  public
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

function TStaticProperties.Fetch(const Name: RawByteString): PZval;
begin
  Result := FApi.ReadStatic(FScope, PAnsiChar(Name), Length(Name), True);
  if Result = nil then
    raise EPhpExtension.Create('Unknown static property');
end;

function TStaticProperties.IsNull(const Name: RawByteString): Boolean;
begin
  Result := ZvalIsNull(Fetch(Name));
end;

function TStaticProperties.GetBool(const Name: RawByteString): Boolean;
begin
  Result := ZvalToBool(Fetch(Name));
end;

function TStaticProperties.GetInt(const Name: RawByteString): Int64;
begin
  Result := ZvalToInt(Fetch(Name));
end;

function TStaticProperties.GetFloat(const Name: RawByteString): Double;
begin
  Result := ZvalToFloat(Fetch(Name));
end;

function TStaticProperties.GetString(const Name: RawByteString): RawByteString;
begin
  Result := ZvalToString(Fetch(Name));
end;

procedure TStaticProperties.SetNull(const Name: RawByteString);
begin
  FApi.StaticNull(FScope, PAnsiChar(Name), Length(Name));
end;

procedure TStaticProperties.SetBool(const Name: RawByteString; Value: Boolean);
begin
  FApi.StaticBool(FScope, PAnsiChar(Name), Length(Name), Ord(Value));
end;

procedure TStaticProperties.SetInt(const Name: RawByteString; Value: Int64);
begin
  FApi.StaticLong(FScope, PAnsiChar(Name), Length(Name), Value);
end;

procedure TStaticProperties.SetFloat(const Name: RawByteString; Value: Double);
begin
  FApi.StaticDouble(FScope, PAnsiChar(Name), Length(Name), Value);
end;

procedure TStaticProperties.SetString(const Name, Value: RawByteString);
begin
  if Length(Value) > MaxStringBytes then
    raise EPhpExtension.Create('String exceeds the size limit');
  FApi.StaticString(FScope, PAnsiChar(Name), Length(Name), PAnsiChar(Value), Length(Value));
end;

function CreateStaticProperties(const Api: TZendClassApi; Scope: Pointer): IPhpProperties;
var
  Instance: TStaticProperties;
begin
  Instance := TStaticProperties.Create;
  Instance.FApi := Api;
  Instance.FScope := Scope;
  Result := Instance;
end;

end.
