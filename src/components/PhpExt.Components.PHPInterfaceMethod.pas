/// A method signature of a TPHPInterface.
unit PhpExt.Components.PHPInterfaceMethod;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.FunctionParams,
  PhpExt.Components.TypedCallable;

type
  TPHPInterfaceMethod = class(TTypedCallable)
  private
    FName: string;
    FParameters: TFunctionParams;
    procedure SetParameters(Value: TFunctionParams);
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(ACollection: TCollection); override;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
  published
    property Name: string read FName write FName;
    property Parameters: TFunctionParams read FParameters write SetParameters;
  end;

implementation

constructor TPHPInterfaceMethod.Create(ACollection: TCollection);
begin
  inherited;
  FParameters := TFunctionParams.Create(Self);
end;

destructor TPHPInterfaceMethod.Destroy;
begin
  FParameters.Free;
  inherited;
end;

procedure TPHPInterfaceMethod.Assign(Source: TPersistent);
begin
  if Source is TPHPInterfaceMethod then
  begin
    inherited;
    FName := TPHPInterfaceMethod(Source).FName;
    FParameters.Assign(TPHPInterfaceMethod(Source).FParameters);
  end
  else
    inherited;
end;

function TPHPInterfaceMethod.GetDisplayName: string;
begin
  Result := FName;
  if Result = '' then
    Result := inherited GetDisplayName;
end;

procedure TPHPInterfaceMethod.SetParameters(Value: TFunctionParams);
begin
  FParameters.Assign(Value);
end;

end.
