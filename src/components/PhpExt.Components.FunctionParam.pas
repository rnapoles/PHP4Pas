/// One parameter of a TPHPFunction.
unit PhpExt.Components.FunctionParam;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Core.Signature, PhpExt.Core.Types, PhpExt.Core.PhpArray,
  PhpExt.Core.PhpCallable;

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
    FArray: IPhpArray;
    FCallable: IPhpCallable;
  public
    constructor Create(ACollection: TCollection); override;
    procedure Assign(Source: TPersistent); override;
    /// Sets Value, AsArray and AsCallable from the argument of a call.
    procedure Receive(const Argument: TPhpValue);
    /// Calls AsCallable. An array result comes back as ArrayToVariant.
    function Call(const Args: array of Variant): Variant;
    /// Nil unless the argument is an array.
    property AsArray: IPhpArray read FArray;
    /// Nil unless the parameter is ptCallable and one was passed. Valid only
    /// during the current call.
    property AsCallable: IPhpCallable read FCallable;
    /// The argument of the current call. Null for arrays and callables.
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

uses
  PhpExt.Core.ExtensionError, PhpExt.Components.VariantValues;

constructor TFunctionParam.Create(ACollection: TCollection);
begin
  inherited;
  FParamType := ptString;
end;

procedure TFunctionParam.Receive(const Argument: TPhpValue);
begin
  FArray := ArrayOf(Argument);
  FCallable := CallableOf(Argument);
  FValue := ToVariant(Argument, FParamType);
end;

function TFunctionParam.Call(const Args: array of Variant): Variant;
var
  Values: array of TPhpValue;
  Answer: TPhpValue;
  I: Integer;
begin
  if FCallable = nil then
    raise EPhpExtension.CreateFmt('Parameter %s holds no callable', [FName]);
  Values := nil;
  SetLength(Values, Length(Args));
  for I := 0 to High(Args) do
    Values[I] := FromVariant(Args[I]);
  Answer := FCallable.Call(Values);
  if Answer.Kind = pvArray then
    Result := ArrayToVariant(ArrayOf(Answer))
  else
    Result := ToVariant(Answer, ptMixed);
end;

procedure TFunctionParam.Assign(Source: TPersistent);
begin
  if Source is TFunctionParam then
  begin
    FName := TFunctionParam(Source).FName;
    FParamType := TFunctionParam(Source).FParamType;
    FValue := TFunctionParam(Source).FValue;
    FArray := TFunctionParam(Source).FArray;
    FCallable := TFunctionParam(Source).FCallable;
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
