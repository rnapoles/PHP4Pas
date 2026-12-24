/// Access to the private properties of the PHP object behind $this.
unit PhpExt.Zend.Objects;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Classes, PhpExt.Zend.Api;

function CreatePhpObject(const Api: TZendClassApi; Scope, Obj: Pointer): IPhpObject;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.Types, PhpExt.Zend.Abi, PhpExt.Zend.Marshal,
  PhpExt.Zend.Resources, PhpExt.Zend.Callables;

type
  TPhpObject = class(TInterfacedObject, IPhpObject)
  private
    FApi: TZendClassApi;
    FScope, FObj: Pointer;
    FPins: array of PZendResource;
    function Fetch(const Name: RawByteString; var Buffer: TZval): PZval;
    function Read(const Name: RawByteString; Expected: Cardinal;
      var Buffer: TZval): PZval;
    procedure Write(const Name: RawByteString; Value: PZval);
    function Resource: PZendResource;
  public
    destructor Destroy; override;
    procedure AttachNative(Instance: TObject);
    function Native: TObject;
    function HasNative: Boolean;
    procedure ReleaseNative;
    procedure SetCallable(const Name: RawByteString; const Value: IPhpCallable);
    function GetCallable(const Name: RawByteString): IPhpCallable;
    procedure CheckFileAccess(const Path: RawByteString);
    function GetInt(const Name: RawByteString): Int64;
    function GetString(const Name: RawByteString): RawByteString;
    procedure SetInt(const Name: RawByteString; Value: Int64);
    procedure SetString(const Name, Value: RawByteString);
  end;

function TPhpObject.Fetch(const Name: RawByteString; var Buffer: TZval): PZval;
begin
  FillChar(Buffer, SizeOf(Buffer), 0);
  Result := FApi.ReadProperty(FScope, FObj, PAnsiChar(Name), Length(Name), True, @Buffer);
  if (Result.TypeInfo and ZvalTypeMask) = IS_REFERENCE then
    Result := @PZendReference(Result.Value.Ptr).Val;
end;

function TPhpObject.Read(const Name: RawByteString; Expected: Cardinal;
  var Buffer: TZval): PZval;
begin
  Result := Fetch(Name, Buffer);
  if (Result.TypeInfo and ZvalTypeMask) <> Expected then
    raise EPhpExtension.Create('Object property has an unexpected type');
end;

{ the property takes its own reference to Value }
procedure TPhpObject.Write(const Name: RawByteString; Value: PZval);
begin
  NativeApi.UpdateProperty(FScope, FObj, PAnsiChar(Name), Length(Name), Value);
end;

{ nil unless the slot holds a live resource of this extension }
function TPhpObject.Resource: PZendResource;
var
  Buffer: TZval;
  Slot: PZval;
begin
  Result := nil;
  Slot := Fetch(NativeProperty, Buffer);
  if (Slot.TypeInfo and ZvalTypeMask) <> IS_RESOURCE then
    Exit;
  Result := Slot.Value.Ptr;
  if (Result.Kind <> NativeKind) or (Result.Ptr = nil) then
    Result := nil;
end;

procedure TPhpObject.AttachNative(Instance: TObject);
var
  Created: PZendResource;
  Value: TZval;
begin
  if (Instance = nil) or (NativeKind < 0) then
  begin
    Instance.Free;
    raise EPhpExtension.Create('Cannot attach a native object');
  end;
  Created := NativeApi.RegisterResource(Instance, NativeKind);
  FillChar(Value, SizeOf(Value), 0);
  Value.Value.Ptr := Created;
  Value.TypeInfo := ZvalResourceRefcounted;
  Write(NativeProperty, @Value);
  NativeApi.ListDelete(Created); { drop our reference; the property keeps one }
end;

{ The extra reference keeps the instance alive if a callback closes or replaces
  it while a method is still using it. }
function TPhpObject.Native: TObject;
var
  Found: PZendResource;
begin
  Found := Resource;
  if Found = nil then
    raise EPhpExtension.Create('The native object is closed');
  Inc(Found.RefCount);
  SetLength(FPins, Length(FPins) + 1);
  FPins[High(FPins)] := Found;
  Result := TObject(Found.Ptr);
end;

function TPhpObject.HasNative: Boolean;
begin
  Result := Resource <> nil;
end;

procedure TPhpObject.ReleaseNative;
var
  Value: TZval;
begin
  FillChar(Value, SizeOf(Value), 0);
  Value.TypeInfo := IS_NULL;
  Write(NativeProperty, @Value);
end;

destructor TPhpObject.Destroy;
var
  I: Integer;
begin
  for I := 0 to High(FPins) do
    NativeApi.ListDelete(FPins[I]);
  inherited;
end;

procedure TPhpObject.SetCallable(const Name: RawByteString; const Value: IPhpCallable);
begin
  if Value = nil then
    raise EPhpExtension.Create('A callable is required');
  Write(Name, CallableSource(Value));
end;

function TPhpObject.GetCallable(const Name: RawByteString): IPhpCallable;
var
  Buffer: TZval;
  Slot: PZval;
begin
  Result := nil;
  Slot := Fetch(Name, Buffer);
  if (Slot.TypeInfo and ZvalTypeMask) <> IS_NULL then
    Result := CaptureCallable(Slot).Callable;
end;

{ Relative paths are refused: PHP and Pascal may disagree on the working
  directory in thread safe builds, which would defeat the check. }
procedure TPhpObject.CheckFileAccess(const Path: RawByteString);
var
  Text: string;
begin
  Text := string(Path);
  if (Pos(#0, Text) > 0) or (Pos('://', Text) > 0) or
    (ExpandFileName(Text) <>
    StringReplace(Text, '/', PathDelim, [rfReplaceAll])) then
    raise EPhpArgument.Create('Path must be an absolute local path');
  if NativeApi.CheckOpenBasedir(PAnsiChar(Path)) <> 0 then
    raise EPhpExtension.Create('open_basedir restriction in effect');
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
