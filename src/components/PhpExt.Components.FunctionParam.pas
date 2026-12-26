/// One parameter of a TPHPFunction.
unit PhpExt.Components.FunctionParam;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Core.Signature;

const
  { PHP4Delphi names of the core types, for existing code }
  tpString = ptString;
  tpInteger = ptInt;
  tpFloat = ptFloat;
  tpBoolean = ptBool;
  tpUnknown = ptMixed;

type

  TFunctionParam = class(TCollectionItem)
  private
    FName: string;
    FParamType: TPhpType;
    FValue: Variant;
  public
    constructor Create(ACollection: TCollection); override;
    procedure Assign(Source: TPersistent); override;
    /// The argument of the current call.
    property Value: Variant read FValue write FValue;
  published
    property Name: string read FName write FName;
    /// The argument is converted to ptString, ptInt, ptFloat or ptBool;
    /// any other type passes it on unchanged.
    property ParamType: TPhpType read FParamType write FParamType default ptString;
  end;

implementation

constructor TFunctionParam.Create(ACollection: TCollection);
begin
  inherited;
  FParamType := ptString;
end;

procedure TFunctionParam.Assign(Source: TPersistent);
begin
  if Source is TFunctionParam then
  begin
    FName := TFunctionParam(Source).FName;
    FParamType := TFunctionParam(Source).FParamType;
    FValue := TFunctionParam(Source).FValue;
  end
  else
    inherited;
end;

end.
