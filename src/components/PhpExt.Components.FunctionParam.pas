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
    FSupplied, FOptional, FDefaultIsNull, FNullable: Boolean;
    FDefaultValue: string;
  public
    constructor Create(ACollection: TCollection); override;
    procedure Assign(Source: TPersistent); override;
    /// The argument of the current call.
    property Value: Variant read FValue write FValue;
    /// False when the current call omitted the argument and Value is the default.
    property Supplied: Boolean read FSupplied write FSupplied;
  published
    property Name: string read FName write FName;
    /// With StrictTypes, PHP may also pass null.
    property Nullable: Boolean read FNullable write FNullable default False;
    /// The argument is converted to ptString, ptInt, ptFloat or ptBool;
    /// any other type passes it on unchanged.
    property ParamType: TPhpType read FParamType write FParamType default ptString;
    /// PHP may omit the argument. Every later parameter must be optional too.
    property Optional: Boolean read FOptional write FOptional default False;
    /// Used when an optional argument is omitted; converted to ParamType.
    property DefaultValue: string read FDefaultValue write FDefaultValue;
    /// The default is null. Required for array and callable parameters.
    property DefaultIsNull: Boolean read FDefaultIsNull write FDefaultIsNull default False;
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
    FSupplied := TFunctionParam(Source).FSupplied;
    FOptional := TFunctionParam(Source).FOptional;
    FDefaultValue := TFunctionParam(Source).FDefaultValue;
    FDefaultIsNull := TFunctionParam(Source).FDefaultIsNull;
    FNullable := TFunctionParam(Source).FNullable;
  end
  else
    inherited;
end;

end.
