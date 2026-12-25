/// A Pascal event handler published as a PHP function.
unit PhpExt.Components.PhpFunction;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.FunctionParams;

type
  TPHPExecute = procedure(Sender: TObject; Parameters: TFunctionParams;
    var ReturnValue: Variant) of object;

  TPHPFunction = class(TCollectionItem)
  private
    FFunctionName: string;
    FParameters: TFunctionParams;
    FOnExecute: TPHPExecute;
    procedure SetParameters(Value: TFunctionParams);
  public
    constructor Create(ACollection: TCollection); override;
    destructor Destroy; override;
  published
    property FunctionName: string read FFunctionName write FFunctionName;
    property Parameters: TFunctionParams read FParameters write SetParameters;
    property OnExecute: TPHPExecute read FOnExecute write FOnExecute;
  end;

implementation

constructor TPHPFunction.Create(ACollection: TCollection);
begin
  inherited;
  FParameters := TFunctionParams.Create(Self);
end;

destructor TPHPFunction.Destroy;
begin
  FParameters.Free;
  inherited;
end;

procedure TPHPFunction.SetParameters(Value: TFunctionParams);
begin
  FParameters.Assign(Value);
end;

end.
