/// TPHPExtension: declares a PHP module. See ExtensionEntry for get_module.
unit PhpExt.Components.PHPExtension;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Core.InfoTable, PhpExt.Core.Settings,
  PhpExt.Components.PhpFunctions, PhpExt.Components.Constants,
  PhpExt.Components.PHPIniEntries;

type
  TPHPModuleInfoEvent = procedure(Sender: TObject; const Table: IInfoTable) of object;

  TPHPExtension = class(TComponent)
  private
    FModuleName, FVersion: string;
    FFunctions: TPHPFunctions;
    FClasses: TList;
    FConstants: TPHPConstants;
    FIniEntries: TPHPIniEntries;
    FSettings: ISettingsReader;
    FOnModuleInit, FOnModuleShutdown, FOnRequestInit, FOnRequestShutdown: TNotifyEvent;
    FOnModuleInfo: TPHPModuleInfoEvent;
    procedure SetConstants(Value: TPHPConstants);
    procedure SetIniEntries(Value: TPHPIniEntries);
    procedure SetFunctions(Value: TPHPFunctions);
    function GetClassCount: Integer;
    function GetClassComponent(Index: Integer): TComponent;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// Set by the module at load time.
    procedure UseSettings(const Reader: ISettingsReader);
    /// The current value of a declared setting; its default before PHP loads it.
    function IniValue(const Name: string): string;
    /// PHP quantity such as 64 or 16K. Raises when malformed.
    function IniInteger(const Name: string): Int64;
    function IniBoolean(const Name: string): Boolean;
    /// Called by TPHPClass.Extension and TPHPInterface.Extension.
    procedure AttachClass(AClass: TComponent);
    procedure DetachClass(AClass: TComponent);
    property ClassCount: Integer read GetClassCount;
    property Classes[Index: Integer]: TComponent read GetClassComponent;
  published
    property ModuleName: string read FModuleName write FModuleName;
    property Version: string read FVersion write FVersion;
    property Functions: TPHPFunctions read FFunctions write SetFunctions;
    property Constants: TPHPConstants read FConstants write SetConstants;
    property IniEntries: TPHPIniEntries read FIniEntries write SetIniEntries;
    property OnModuleInit: TNotifyEvent read FOnModuleInit write FOnModuleInit;
    property OnModuleShutdown: TNotifyEvent read FOnModuleShutdown write FOnModuleShutdown;
    property OnRequestInit: TNotifyEvent read FOnRequestInit write FOnRequestInit;
    property OnRequestShutdown: TNotifyEvent read FOnRequestShutdown write FOnRequestShutdown;
    property OnModuleInfo: TPHPModuleInfoEvent read FOnModuleInfo write FOnModuleInfo;
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.ExtensionError, PhpExt.Components.PHPIniEntry;

constructor TPHPExtension.Create(AOwner: TComponent);
begin
  inherited;
  FVersion := '1.0.0';
  FFunctions := TPHPFunctions.Create(Self);
  FClasses := TList.Create;
  FConstants := TPHPConstants.Create(Self);
  FIniEntries := TPHPIniEntries.Create(Self);
end;

destructor TPHPExtension.Destroy;
begin
  inherited; { sends the free notifications first }
  FIniEntries.Free;
  FConstants.Free;
  FClasses.Free;
  FFunctions.Free;
end;

procedure TPHPExtension.SetConstants(Value: TPHPConstants);
begin
  FConstants.Assign(Value);
end;

procedure TPHPExtension.SetIniEntries(Value: TPHPIniEntries);
begin
  FIniEntries.Assign(Value);
end;

procedure TPHPExtension.UseSettings(const Reader: ISettingsReader);
begin
  FSettings := Reader;
end;

function TPHPExtension.IniValue(const Name: string): string;
var
  Entry: TPHPIniEntry;
  Raw: RawByteString;
begin
  Entry := FIniEntries.ByName(Name);
  if Entry = nil then
    raise EPhpExtension.CreateFmt('Unknown setting %s', [Name]);
  Result := Entry.DefaultValue;
  if (FSettings <> nil) and FSettings.TryRead(UTF8Encode(Name), Raw) then
  {$IFDEF FPC}
    Result := string(AnsiString(Raw));
  {$ELSE}
    Result := UTF8ToString(Raw);
  {$ENDIF}
end;

function TPHPExtension.IniInteger(const Name: string): Int64;
begin
  if not TryParseQuantity(UTF8Encode(IniValue(Name)), Result) then
    raise EPhpExtension.CreateFmt('Setting %s is not a number', [Name]);
end;

function TPHPExtension.IniBoolean(const Name: string): Boolean;
begin
  Result := IniToBool(UTF8Encode(IniValue(Name)));
end;

procedure TPHPExtension.AttachClass(AClass: TComponent);
begin
  if FClasses.IndexOf(AClass) < 0 then
  begin
    FClasses.Add(AClass);
    AClass.FreeNotification(Self);
  end;
end;

procedure TPHPExtension.DetachClass(AClass: TComponent);
begin
  FClasses.Remove(AClass);
end;

procedure TPHPExtension.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (FClasses <> nil) then
    FClasses.Remove(AComponent);
end;

function TPHPExtension.GetClassCount: Integer;
begin
  Result := FClasses.Count;
end;

function TPHPExtension.GetClassComponent(Index: Integer): TComponent;
begin
  Result := TComponent(FClasses[Index]);
end;

procedure TPHPExtension.SetFunctions(Value: TPHPFunctions);
begin
  FFunctions.Assign(Value);
end;

end.
