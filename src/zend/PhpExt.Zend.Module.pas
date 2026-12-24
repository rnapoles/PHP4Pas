/// Builds the zend_module_entry returned by get_module.
unit PhpExt.Zend.Module;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Signature, PhpExt.Core.Registry, PhpExt.Zend.Abi;

type
  /// A zero-terminated zend_function_entry array and the buffers it points to.
  TFunctionTable = class
  private
    FFunctions: array of TZendFunctionEntry;
    FArgInfos: array of array of TZendArgInfo;
    FDefaults: array of RawByteString;
    procedure Build(Index: Integer; Signature: TPhpSignature;
      Handler: TZifHandler; Flags: Cardinal);
  public
    /// The definitions must outlive the table.
    constructor Create(const Signatures: array of TPhpSignature;
      Handler: TZifHandler; Flags: Cardinal);
    function First: PZendFunctionEntry;
  end;

  /// Owns every buffer referenced by the engine; keep it alive until unload.
  TPhpModule = class
  private
    FName, FVersion, FBuildId: AnsiString;
    FRegistry: TFunctionRegistry;
    FTable: TFunctionTable;
    FEntry: TZendModuleEntry;
  public
    /// Takes ownership of Registry.
    constructor Create(const Name, Version: AnsiString;
      Registry: TFunctionRegistry; Handler: TZifHandler);
    destructor Destroy; override;
    function Entry: PZendModuleEntry;
    property Registry: TFunctionRegistry read FRegistry;
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};

function TypeMask(Kind: TPhpType; Nullable: Boolean): Cardinal;
const
  Masks: array[TPhpType] of Cardinal = (0, MayBeAny, MayBeBool, MayBeLong,
    MayBeDouble, MayBeString, MayBeArray, MayBeVoid, MayBeCallable);
begin
  Result := Masks[Kind];
  if Nullable then
    Result := Result or MayBeNull;
end;

constructor TFunctionTable.Create(const Signatures: array of TPhpSignature;
  Handler: TZifHandler; Flags: Cardinal);
var
  I: Integer;
begin
  inherited Create;
  SetLength(FFunctions, Length(Signatures) + 1); { last entry stays zeroed }
  SetLength(FArgInfos, Length(Signatures));
  FillChar(FFunctions[0], Length(FFunctions) * SizeOf(TZendFunctionEntry), 0);
  for I := 0 to High(Signatures) do
    Build(I, Signatures[I], Handler, Flags);
end;

procedure TFunctionTable.Build(Index: Integer; Signature: TPhpSignature;
  Handler: TZifHandler; Flags: Cardinal);
var
  I: Integer;
  Item: TPhpParam;
begin
  SetLength(FArgInfos[Index], Signature.Count + 1);
  FillChar(FArgInfos[Index][0], Length(FArgInfos[Index]) * SizeOf(TZendArgInfo), 0);
  { entry 0: number of required arguments and the return type }
  FArgInfos[Index][0].Name := Pointer(NativeUInt(Signature.Required));
  FArgInfos[Index][0].TypeMask := TypeMask(Signature.Returns, Signature.ReturnNullable);
  for I := 0 to Signature.Count - 1 do
  begin
    Item := Signature[I];
    FArgInfos[Index][I + 1].Name := PAnsiChar(Signature[I].Name);
    FArgInfos[Index][I + 1].TypeMask := TypeMask(Item.Kind, Item.Nullable);
    if Item.ByRef then
      FArgInfos[Index][I + 1].TypeMask :=
        FArgInfos[Index][I + 1].TypeMask or ArgByReference;
    if Item.Optional then
    begin
      SetLength(FDefaults, Length(FDefaults) + 1);
      FDefaults[High(FDefaults)] := DefaultLiteral(Item.Default);
      FArgInfos[Index][I + 1].DefaultValue := PAnsiChar(FDefaults[High(FDefaults)]);
    end;
  end;

  FFunctions[Index].FName := PAnsiChar(Signature.Name);
  FFunctions[Index].Handler := Handler;
  FFunctions[Index].ArgInfo := @FArgInfos[Index][0];
  FFunctions[Index].NumArgs := Cardinal(Signature.Count);
  FFunctions[Index].Flags := Flags;
end;

function TFunctionTable.First: PZendFunctionEntry;
begin
  Result := @FFunctions[0];
end;

constructor TPhpModule.Create(const Name, Version: AnsiString;
  Registry: TFunctionRegistry; Handler: TZifHandler);
var
  Signatures: array of TPhpSignature;
  I: Integer;
begin
  inherited Create;
  FRegistry := Registry;
  FName := Name;
  FVersion := Version;
  FBuildId := AnsiString('API' + IntToStr(PhpModuleApi) + PhpThreadTag + PhpBuildSystem);
  SetLength(Signatures, Registry.Count);
  for I := 0 to Registry.Count - 1 do
    Signatures[I] := Registry[I].Signature;
  FTable := TFunctionTable.Create(Signatures, Handler, 0);

  FillChar(FEntry, SizeOf(FEntry), 0);
  FEntry.Size := SizeOf(FEntry);
  FEntry.ZendApi := PhpModuleApi;
  FEntry.Zts := PhpZts;
  FEntry.Name := PAnsiChar(FName);
  FEntry.Functions := FTable.First;
  FEntry.Version := PAnsiChar(FVersion);
  FEntry.BuildId := PAnsiChar(FBuildId);
end;

destructor TPhpModule.Destroy;
begin
  FTable.Free;
  FRegistry.Free;
  inherited;
end;

function TPhpModule.Entry: PZendModuleEntry;
begin
  Result := @FEntry;
end;

end.
