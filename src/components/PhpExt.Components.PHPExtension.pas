/// TPHPExtension: declares a PHP module. See ExtensionEntry for get_module.
unit PhpExt.Components.PHPExtension;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Core.InfoTable, PhpExt.Components.PhpFunctions;

type
  TPHPModuleInfoEvent = procedure(Sender: TObject; const Table: IInfoTable) of object;

  TPHPExtension = class(TComponent)
  private
    FModuleName, FVersion: string;
    FFunctions: TPHPFunctions;
    FClasses: TList;
    FOnModuleInit, FOnModuleShutdown, FOnRequestInit, FOnRequestShutdown: TNotifyEvent;
    FOnModuleInfo: TPHPModuleInfoEvent;
    procedure SetFunctions(Value: TPHPFunctions);
    function GetClassCount: Integer;
    function GetClassComponent(Index: Integer): TComponent;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// Called by TPHPClass.Extension. Classes register in this order.
    procedure AttachClass(AClass: TComponent);
    procedure DetachClass(AClass: TComponent);
    property ClassCount: Integer read GetClassCount;
    property Classes[Index: Integer]: TComponent read GetClassComponent;
  published
    property ModuleName: string read FModuleName write FModuleName;
    property Version: string read FVersion write FVersion;
    property Functions: TPHPFunctions read FFunctions write SetFunctions;
    property OnModuleInit: TNotifyEvent read FOnModuleInit write FOnModuleInit;
    property OnModuleShutdown: TNotifyEvent read FOnModuleShutdown write FOnModuleShutdown;
    property OnRequestInit: TNotifyEvent read FOnRequestInit write FOnRequestInit;
    property OnRequestShutdown: TNotifyEvent read FOnRequestShutdown write FOnRequestShutdown;
    property OnModuleInfo: TPHPModuleInfoEvent read FOnModuleInfo write FOnModuleInfo;
  end;

implementation

constructor TPHPExtension.Create(AOwner: TComponent);
begin
  inherited;
  FVersion := '1.0.0';
  FFunctions := TPHPFunctions.Create(Self);
  FClasses := TList.Create;
end;

destructor TPHPExtension.Destroy;
begin
  inherited; { sends the free notifications first }
  FClasses.Free;
  FFunctions.Free;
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
