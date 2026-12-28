unit PhpExt.Zend.FunctionTable;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Signature,
  PhpExt.Zend.Abi;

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
    /// Abstract entries (see Flags) get no handler.
{$IFDEF FPC}{$HINTS OFF}{$ENDIF} { FPC 3.2 misreads const open arrays }
    constructor Create(const Signatures: array of TPhpSignature;
      const Flags: array of Cardinal; Handler: TZifHandler);
    function First: PZendFunctionEntry;
  end;


implementation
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
  const Flags: array of Cardinal; Handler: TZifHandler);
var
  I: Integer;
begin
  inherited Create;
  SetLength(FFunctions, Length(Signatures) + 1); { last entry stays zeroed }
  SetLength(FArgInfos, Length(Signatures));
  FillChar(FFunctions[0], Length(FFunctions) * SizeOf(TZendFunctionEntry), 0);
  for I := 0 to High(Signatures) do
    Build(I, Signatures[I], Handler, Flags[I]);
end;
{$IFDEF FPC}{$HINTS ON}{$ENDIF}

procedure TFunctionTable.Build(Index: Integer; Signature: TPhpSignature;
  Handler: TZifHandler; Flags: Cardinal);
var
  I: Integer;
  Item: TPhpParam;
begin
  SetLength(FArgInfos[Index], Signature.Count + 1);
  FillChar(FArgInfos[Index][0], Length(FArgInfos[Index]) * SizeOf(TZendArgInfo), 0);
  { entry 0: number of required arguments and the return type }
{$IFDEF FPC}{$HINTS OFF}{$ENDIF} { pointer arithmetic is intended here }
  FArgInfos[Index][0].Name := Pointer(NativeUInt(Signature.Required));
{$IFDEF FPC}{$HINTS ON}{$ENDIF}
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
  if (Flags and ZendAccAbstract) = 0 then
    FFunctions[Index].Handler := Handler;
  FFunctions[Index].ArgInfo := @FArgInfos[Index][0];
  FFunctions[Index].NumArgs := Cardinal(Signature.Count);
  FFunctions[Index].Flags := Flags;
end;

function TFunctionTable.First: PZendFunctionEntry;
begin
  Result := @FFunctions[0];
end;


end.
