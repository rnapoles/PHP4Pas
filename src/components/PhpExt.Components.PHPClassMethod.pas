/// One method of a TPHPClass.
unit PhpExt.Components.PHPClassMethod;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.FunctionParams, PhpExt.Components.PHPClassInstance,
  PhpExt.Components.PHPPropertyValues,
  PhpExt.Components.TypedCallable;

type
  TPHPClassMethodExecute = procedure(Sender: TObject; Instance: TPHPClassInstance;
    Parameters: TFunctionParams; var ReturnValue: Variant) of object;

  /// Statics reads and writes the static properties of the class.
  TPHPStaticMethodExecute = procedure(Sender: TObject; Statics: TPHPPropertyValues;
    Parameters: TFunctionParams; var ReturnValue: Variant) of object;

  TPHPClassMethod = class(TTypedCallable)
  private
    FName: string;
    FTag: Integer;
    FParameters: TFunctionParams;
    FOnExecute: TPHPClassMethodExecute;
    FIsStatic: Boolean;
    FOnExecuteStatic: TPHPStaticMethodExecute;
    procedure SetParameters(Value: TFunctionParams);
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(ACollection: TCollection); override;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
  published
    /// __construct declares the constructor.
    property Name: string read FName write FName;
    property Tag: Integer read FTag write FTag default 0;
    property Parameters: TFunctionParams read FParameters write SetParameters;
    property OnExecute: TPHPClassMethodExecute read FOnExecute write FOnExecute;
    /// A static method raises OnExecuteStatic instead of OnExecute.
    property IsStatic: Boolean read FIsStatic write FIsStatic default False;
    property OnExecuteStatic: TPHPStaticMethodExecute read FOnExecuteStatic
      write FOnExecuteStatic;
  end;

implementation

constructor TPHPClassMethod.Create(ACollection: TCollection);
begin
  inherited;
  FParameters := TFunctionParams.Create(Self);
end;

destructor TPHPClassMethod.Destroy;
begin
  FParameters.Free;
  inherited;
end;

procedure TPHPClassMethod.Assign(Source: TPersistent);
begin
  if Source is TPHPClassMethod then
  begin
    inherited;
    FName := TPHPClassMethod(Source).FName;
    FTag := TPHPClassMethod(Source).FTag;
    FParameters.Assign(TPHPClassMethod(Source).FParameters);
    FOnExecute := TPHPClassMethod(Source).FOnExecute;
    FIsStatic := TPHPClassMethod(Source).FIsStatic;
    FOnExecuteStatic := TPHPClassMethod(Source).FOnExecuteStatic;
  end
  else
    inherited;
end;

function TPHPClassMethod.GetDisplayName: string;
begin
  Result := FName;
  if Result = '' then
    Result := inherited GetDisplayName;
end;

procedure TPHPClassMethod.SetParameters(Value: TFunctionParams);
begin
  FParameters.Assign(Value);
end;

end.
