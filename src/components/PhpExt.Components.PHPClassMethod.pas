/// One method of a TPHPClass.
unit PhpExt.Components.PHPClassMethod;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.FunctionParams, PhpExt.Components.PHPClassInstance;

type
  TPHPClassMethodExecute = procedure(Sender: TObject; Instance: TPHPClassInstance;
    Parameters: TFunctionParams; var ReturnValue: Variant) of object;

  TPHPClassMethod = class(TCollectionItem)
  private
    FName: string;
    FTag: Integer;
    FParameters: TFunctionParams;
    FOnExecute: TPHPClassMethodExecute;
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
    FName := TPHPClassMethod(Source).FName;
    FTag := TPHPClassMethod(Source).FTag;
    FParameters.Assign(TPHPClassMethod(Source).FParameters);
    FOnExecute := TPHPClassMethod(Source).FOnExecute;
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
