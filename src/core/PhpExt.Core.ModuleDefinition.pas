/// Everything a module declares, for an extension or an embedding host.
unit PhpExt.Core.ModuleDefinition;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Registry, PhpExt.Core.ClassRegistry, PhpExt.Core.Constants,
  PhpExt.Core.IniRegistry, PhpExt.Core.ModuleLifecycle, PhpExt.Core.ModuleInfo;

type
  TModuleDefinition = class
  private
    FName, FVersion: AnsiString;
    FFunctions: TFunctionRegistry;
    FClasses: TClassRegistry;
    FConstants: TConstantRegistry;
    FSettings: TIniRegistry;
    FLifecycle: IModuleLifecycle;
    FInfo: IModuleInfo;
  public
    constructor Create(const AName, AVersion: AnsiString);
    destructor Destroy; override;
    /// Transfers ownership of the function registry to the caller.
    function ReleaseFunctions: TFunctionRegistry;
    property Name: AnsiString read FName;
    property Version: AnsiString read FVersion;
    property Functions: TFunctionRegistry read FFunctions;
    property Classes: TClassRegistry read FClasses;
    property Constants: TConstantRegistry read FConstants;
    property Settings: TIniRegistry read FSettings;
    property Lifecycle: IModuleLifecycle read FLifecycle write FLifecycle;
    property Info: IModuleInfo read FInfo write FInfo;
  end;

implementation

uses
  PhpExt.Core.ExtensionError, PhpExt.Core.Signature;

constructor TModuleDefinition.Create(const AName, AVersion: AnsiString);
begin
  inherited Create;
  if not IsValidPhpIdentifier(AName) then
    raise EPhpExtension.Create('Invalid module name');
  FName := AName;
  FVersion := AVersion;
  FFunctions := TFunctionRegistry.Create;
  FClasses := TClassRegistry.Create;
  FConstants := TConstantRegistry.Create;
  FSettings := TIniRegistry.Create(AName);
end;

destructor TModuleDefinition.Destroy;
begin
  FSettings.Free;
  FConstants.Free;
  FClasses.Free;
  FFunctions.Free;
  inherited;
end;

function TModuleDefinition.ReleaseFunctions: TFunctionRegistry;
begin
  Result := FFunctions;
  FFunctions := nil;
end;

end.
