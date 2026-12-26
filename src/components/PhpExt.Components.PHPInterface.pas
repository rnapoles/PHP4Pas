/// TPHPInterface: a PHP interface that TPHPClasses of the module implement.
unit PhpExt.Components.PHPInterface;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.PHPInterfaceMethods, PhpExt.Components.Constants,
  PhpExt.Components.PHPExtension;

type
  TPHPInterface = class(TComponent)
  private
    FPHPInterfaceName: string;
    FExtends: TStrings;
    FMethods: TPHPInterfaceMethods;
    FConstants: TPHPConstants;
    FExtension: TPHPExtension;
    procedure SetExtends(Value: TStrings);
    procedure SetMethods(Value: TPHPInterfaceMethods);
    procedure SetConstants(Value: TPHPConstants);
    procedure SetExtension(Value: TPHPExtension);
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property PHPInterfaceName: string read FPHPInterfaceName write FPHPInterfaceName;
    /// Names of TPHPInterfaces of the same module.
    property ExtendsInterfaces: TStrings read FExtends write SetExtends;
    property Methods: TPHPInterfaceMethods read FMethods write SetMethods;
    property Constants: TPHPConstants read FConstants write SetConstants;
    property Extension: TPHPExtension read FExtension write SetExtension;
  end;

implementation

constructor TPHPInterface.Create(AOwner: TComponent);
begin
  inherited;
  FExtends := TStringList.Create;
  FMethods := TPHPInterfaceMethods.Create(Self);
  FConstants := TPHPConstants.Create(Self);
end;

destructor TPHPInterface.Destroy;
begin
  inherited;
  FConstants.Free;
  FMethods.Free;
  FExtends.Free;
end;

procedure TPHPInterface.SetExtension(Value: TPHPExtension);
begin
  if Value = FExtension then
    Exit;
  if FExtension <> nil then
    FExtension.DetachClass(Self);
  FExtension := Value;
  if FExtension <> nil then
  begin
    FExtension.AttachClass(Self);
    FExtension.FreeNotification(Self);
  end;
end;

procedure TPHPInterface.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FExtension) then
    FExtension := nil;
end;

procedure TPHPInterface.SetExtends(Value: TStrings);
begin
  FExtends.Assign(Value);
end;

procedure TPHPInterface.SetMethods(Value: TPHPInterfaceMethods);
begin
  FMethods.Assign(Value);
end;

procedure TPHPInterface.SetConstants(Value: TPHPConstants);
begin
  FConstants.Assign(Value);
end;

end.
