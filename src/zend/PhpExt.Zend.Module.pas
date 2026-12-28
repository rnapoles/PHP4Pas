/// Builds the zend_module_entry returned by get_module.
unit PhpExt.Zend.Module;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Signature, PhpExt.Core.Registry, PhpExt.Zend.Abi,
  PhpExt.Zend.FunctionTable;

type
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

constructor TPhpModule.Create(const Name, Version: AnsiString;
  Registry: TFunctionRegistry; Handler: TZifHandler);
var
  Signatures: array of TPhpSignature;
  Flags: array of Cardinal;
  I: Integer;
begin
  inherited Create;
  FRegistry := Registry;
  FName := Name;
  FVersion := Version;
  FBuildId := AnsiString('API' + IntToStr(PhpModuleApi) + PhpThreadTag + PhpBuildSystem);
  Signatures := nil;
  SetLength(Signatures, Registry.Count);
  for I := 0 to Registry.Count - 1 do
    Signatures[I] := Registry[I].Signature;
  Flags := nil;
  SetLength(Flags, Registry.Count); { plain functions have no flags }
  FTable := TFunctionTable.Create(Signatures, Flags, Handler);

  FEntry := Default(TZendModuleEntry);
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
