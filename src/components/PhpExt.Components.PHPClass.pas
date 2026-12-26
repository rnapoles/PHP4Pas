/// TPHPClass: a PHP class whose methods are Pascal events.
unit PhpExt.Components.PHPClass;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.ClassProperties, PhpExt.Components.PHPClassMethods,
  PhpExt.Components.PHPExtension;

type
  TPHPClass = class(TComponent)
  private
    FPHPClassName: string;
    FProperties: TClassProperties;
    FMethods: TPHPClassMethods;
    FExtension: TPHPExtension;
    procedure SetProperties(Value: TClassProperties);
    procedure SetMethods(Value: TPHPClassMethods);
    procedure SetExtension(Value: TPHPExtension);
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property PHPClassName: string read FPHPClassName write FPHPClassName;
    property Properties: TClassProperties read FProperties write SetProperties;
    property Methods: TPHPClassMethods read FMethods write SetMethods;
    /// The module that exposes the class.
    property Extension: TPHPExtension read FExtension write SetExtension;
  end;

implementation

constructor TPHPClass.Create(AOwner: TComponent);
begin
  inherited;
  FProperties := TClassProperties.Create(Self);
  FMethods := TPHPClassMethods.Create(Self);
end;

destructor TPHPClass.Destroy;
begin
  inherited;
  FMethods.Free;
  FProperties.Free;
end;

procedure TPHPClass.SetExtension(Value: TPHPExtension);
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

procedure TPHPClass.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FExtension) then
    FExtension := nil;
end;

procedure TPHPClass.SetProperties(Value: TClassProperties);
begin
  FProperties.Assign(Value);
end;

procedure TPHPClass.SetMethods(Value: TPHPClassMethods);
begin
  FMethods.Assign(Value);
end;

end.
