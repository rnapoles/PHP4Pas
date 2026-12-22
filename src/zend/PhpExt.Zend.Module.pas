/// Builds the zend_module_entry returned by get_module.
unit PhpExt.Zend.Module;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Registry, PhpExt.Zend.Abi;

type
  /// A zero-terminated zend_function_entry array and the buffers it points to.
  TFunctionTable = class
  private
    FFunctions: array of TZendFunctionEntry;
    FArgInfos: array of array of TZendArgInfo;
    procedure Build(Index: Integer; Definition: TFunctionDefinition;
      Handler: TZifHandler; Flags: Cardinal);
  public
    /// The definitions must outlive the table.
    constructor Create(const Definitions: array of TFunctionDefinition;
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

constructor TFunctionTable.Create(const Definitions: array of TFunctionDefinition;
  Handler: TZifHandler; Flags: Cardinal);
var
  I: Integer;
begin
  inherited Create;
  SetLength(FFunctions, Length(Definitions) + 1); { last entry stays zeroed }
  SetLength(FArgInfos, Length(Definitions));
  FillChar(FFunctions[0], Length(FFunctions) * SizeOf(TZendFunctionEntry), 0);
  for I := 0 to High(Definitions) do
    Build(I, Definitions[I], Handler, Flags);
end;

procedure TFunctionTable.Build(Index: Integer; Definition: TFunctionDefinition;
  Handler: TZifHandler; Flags: Cardinal);
var
  I: Integer;
begin
  SetLength(FArgInfos[Index], Length(Definition.Params) + 1);
  FillChar(FArgInfos[Index][0], Length(FArgInfos[Index]) * SizeOf(TZendArgInfo), 0);
  FArgInfos[Index][0].Name := Pointer(NativeUInt(Length(Definition.Params)));
  for I := 0 to High(Definition.Params) do
    FArgInfos[Index][I + 1].Name := PAnsiChar(Definition.Params[I]);

  FFunctions[Index].FName := PAnsiChar(Definition.Name);
  FFunctions[Index].Handler := Handler;
  FFunctions[Index].ArgInfo := @FArgInfos[Index][0];
  FFunctions[Index].NumArgs := Cardinal(Length(Definition.Params));
  FFunctions[Index].Flags := Flags;
end;

function TFunctionTable.First: PZendFunctionEntry;
begin
  Result := @FFunctions[0];
end;

constructor TPhpModule.Create(const Name, Version: AnsiString;
  Registry: TFunctionRegistry; Handler: TZifHandler);
var
  Definitions: array of TFunctionDefinition;
  I: Integer;
begin
  inherited Create;
  FRegistry := Registry;
  FName := Name;
  FVersion := Version;
  FBuildId := AnsiString('API' + IntToStr(PhpModuleApi) + PhpThreadTag + PhpBuildSystem);
  SetLength(Definitions, Registry.Count);
  for I := 0 to Registry.Count - 1 do
    Definitions[I] := Registry[I];
  FTable := TFunctionTable.Create(Definitions, Handler, 0);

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
