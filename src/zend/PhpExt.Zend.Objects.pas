/// Access to the private properties of the PHP object behind $this.
unit PhpExt.Zend.Objects;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Classes, PhpExt.Zend.Api;

function CreatePhpObject(const Api: TZendClassApi; Scope, Obj: Pointer): IPhpObject;

implementation

uses
  PhpExt.Core.Types, PhpExt.Zend.Abi, PhpExt.Zend.Marshal;

type
  TPhpObject = class(TInterfacedObject, IPhpObject)
  private
    FApi: TZendClassApi;
    FScope, FObj: Pointer;
    function Read(const Name: RawByteString; Expected: Cardinal;
      var Buffer: TZval): PZval;
  public
    function GetInt(const Name: RawByteString): Int64;
    function GetString(const Name: RawByteString): RawByteString;
    procedure SetInt(const Name: RawByteString; Value: Int64);
    procedure SetString(const Name, Value: RawByteString);
  end;

function TPhpObject.Read(const Name: RawByteString; Expected: Cardinal;
  var Buffer: TZval): PZval;
begin
  FillChar(Buffer, SizeOf(Buffer), 0);
  Result := FApi.ReadProperty(FScope, FObj, PAnsiChar(Name), Length(Name), True, @Buffer);
  if (Result.TypeInfo and ZvalTypeMask) = IS_REFERENCE then
    Result := @PZendReference(Result.Value.Ptr).Val;
  if (Result.TypeInfo and ZvalTypeMask) <> Expected then
    raise EPhpExtension.Create('Object property has an unexpected type');
end;

function TPhpObject.GetInt(const Name: RawByteString): Int64;
var
  Buffer: TZval;
begin
  Result := Read(Name, IS_LONG, Buffer).Value.Lval;
end;

function TPhpObject.GetString(const Name: RawByteString): RawByteString;
var
  Buffer: TZval;
begin
  Result := ZendStringToRaw(Read(Name, IS_STRING, Buffer).Value.Ptr);
end;

procedure TPhpObject.SetInt(const Name: RawByteString; Value: Int64);
begin
  FApi.UpdateLong(FScope, FObj, PAnsiChar(Name), Length(Name), Value);
end;

procedure TPhpObject.SetString(const Name, Value: RawByteString);
begin
  if Length(Value) > MaxStringBytes then
    raise EPhpExtension.Create('String exceeds the size limit');
  FApi.UpdateString(FScope, FObj, PAnsiChar(Name), Length(Name),
    PAnsiChar(Value), Length(Value));
end;

function CreatePhpObject(const Api: TZendClassApi; Scope, Obj: Pointer): IPhpObject;
var
  Instance: TPhpObject;
begin
  Instance := TPhpObject.Create;
  Instance.FApi := Api;
  Instance.FScope := Scope;
  Instance.FObj := Obj;
  Result := Instance;
end;

end.
