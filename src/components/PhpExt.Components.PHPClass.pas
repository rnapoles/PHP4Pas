/// TPHPClass: a PHP class whose methods are Pascal events.
unit PhpExt.Components.PHPClass;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Core.Members, PhpExt.Core.ClassDefinition,
  PhpExt.Components.ClassProperties, PhpExt.Components.PHPClassMethods,
  PhpExt.Components.Constants,
  PhpExt.Components.PHPExtension, PhpExt.Components.PHPClassInstance;

type
  TPHPClass = class(TComponent)
  private
    FPHPClassName: string;
    FProperties: TClassProperties;
    FMethods: TPHPClassMethods;
    FExtension: TPHPExtension;
    FParentClass: string;
    FBuiltInParent: TBuiltInParent;
    FImplements: TStrings;
    FConstants: TPHPConstants;
    FNativeObject: Boolean;
    FDefinition: TClassDefinition;
    procedure SetImplements(Value: TStrings);
    procedure SetConstants(Value: TPHPConstants);
    procedure SetProperties(Value: TClassProperties);
    procedure SetMethods(Value: TPHPClassMethods);
    procedure SetExtension(Value: TPHPExtension);
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// Called by ClassBuilder. The definition must outlive the component's use.
    procedure BindDefinition(ADefinition: TClassDefinition);
    /// A new PHP object of this class, for use inside an OnExecute event.
    /// Property defaults apply and __construct is not called. Free the result;
    /// the PHP object survives when ToVariant was handed to PHP.
    function ProduceInstance: TPHPClassInstance;
  published
    property PHPClassName: string read FPHPClassName write FPHPClassName;
    property Properties: TClassProperties read FProperties write SetProperties;
    property Methods: TPHPClassMethods read FMethods write SetMethods;
    property Constants: TPHPConstants read FConstants write SetConstants;
    /// Name of another TPHPClass of the same module.
    property ParentClass: string read FParentClass write FParentClass;
    /// A PHP exception class to extend. Excludes ParentClass.
    property BuiltInParent: TBuiltInParent read FBuiltInParent write FBuiltInParent
      default bpNone;
    /// Names of TPHPInterfaces of the same module.
    property ImplementsInterfaces: TStrings read FImplements write SetImplements;
    /// Lets methods attach a Pascal object that PHP frees with the instance.
    /// Only this class's own methods reach it, and clones share it.
    property NativeObject: Boolean read FNativeObject write FNativeObject
      default False;
    /// The module that exposes the class.
    property Extension: TPHPExtension read FExtension write SetExtension;
  end;

implementation

uses
  PhpExt.Core.ObjectFactory, PhpExt.Core.ExtensionError,
  PhpExt.Components.DeclaredProperties;

procedure TPHPClass.BindDefinition(ADefinition: TClassDefinition);
begin
  FDefinition := ADefinition;
end;

function TPHPClass.ProduceInstance: TPHPClassInstance;
begin
  if FDefinition = nil then
    raise EPhpExtension.CreateFmt('Class %s is not part of a module', [FPHPClassName]);
  Result := TPHPClassInstance.CreateProduced(NewPhpObject(FDefinition),
    DeclaredProperties(FExtension, Self, False), FNativeObject);
end;

constructor TPHPClass.Create(AOwner: TComponent);
begin
  inherited;
  FProperties := TClassProperties.Create(Self);
  FMethods := TPHPClassMethods.Create(Self);
  FConstants := TPHPConstants.Create(Self);
  FImplements := TStringList.Create;
end;

destructor TPHPClass.Destroy;
begin
  inherited;
  FImplements.Free;
  FConstants.Free;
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

procedure TPHPClass.SetImplements(Value: TStrings);
begin
  FImplements.Assign(Value);
end;

procedure TPHPClass.SetConstants(Value: TPHPConstants);
begin
  FConstants.Assign(Value);
end;

procedure TPHPClass.SetMethods(Value: TPHPClassMethods);
begin
  FMethods.Assign(Value);
end;

end.
