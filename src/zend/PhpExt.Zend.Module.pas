/// Builds the zend_module_entry returned by get_module.
unit PhpExt.Zend.Module;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Registry, PhpExt.Zend.Abi;

type
  /// Owns every buffer referenced by the engine; keep it alive until unload.
  TPhpModule = class
  private
    FName, FVersion, FBuildId: AnsiString;
    FRegistry: TFunctionRegistry;
    FFunctions: array of TZendFunctionEntry;
    FArgInfos: array of array of TZendArgInfo;
    FEntry: TZendModuleEntry;
    procedure BuildFunction(Index: Integer; Handler: TZifHandler);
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

constructor TPhpModule.Create(const Name, Version: AnsiString;
  Registry: TFunctionRegistry; Handler: TZifHandler);
var
  I: Integer;
begin
  inherited Create;
  FRegistry := Registry;
  FName := Name;
  FVersion := Version;
  FBuildId := AnsiString('API' + IntToStr(PhpModuleApi) + PhpThreadTag + PhpBuildSystem);

  SetLength(FFunctions, Registry.Count + 1); { last entry stays zeroed }
  SetLength(FArgInfos, Registry.Count);
  FillChar(FFunctions[0], Length(FFunctions) * SizeOf(TZendFunctionEntry), 0);
  for I := 0 to Registry.Count - 1 do
    BuildFunction(I, Handler);

  FillChar(FEntry, SizeOf(FEntry), 0);
  FEntry.Size := SizeOf(FEntry);
  FEntry.ZendApi := PhpModuleApi;
  FEntry.Zts := PhpZts;
  FEntry.Name := PAnsiChar(FName);
  FEntry.Functions := @FFunctions[0];
  FEntry.Version := PAnsiChar(FVersion);
  FEntry.BuildId := PAnsiChar(FBuildId);
end;

procedure TPhpModule.BuildFunction(Index: Integer; Handler: TZifHandler);
var
  Definition: TFunctionDefinition;
  I: Integer;
begin
  Definition := FRegistry[Index];
  SetLength(FArgInfos[Index], Length(Definition.Params) + 1);
  FillChar(FArgInfos[Index][0], Length(FArgInfos[Index]) * SizeOf(TZendArgInfo), 0);
  FArgInfos[Index][0].Name := Pointer(NativeUInt(Length(Definition.Params)));
  for I := 0 to High(Definition.Params) do
    FArgInfos[Index][I + 1].Name := PAnsiChar(Definition.Params[I]);

  FFunctions[Index].FName := PAnsiChar(Definition.Name);
  FFunctions[Index].Handler := Handler;
  FFunctions[Index].ArgInfo := @FArgInfos[Index][0];
  FFunctions[Index].NumArgs := Cardinal(Length(Definition.Params));
end;

destructor TPhpModule.Destroy;
begin
  FRegistry.Free;
  inherited;
end;

function TPhpModule.Entry: PZendModuleEntry;
begin
  Result := @FEntry;
end;

end.
