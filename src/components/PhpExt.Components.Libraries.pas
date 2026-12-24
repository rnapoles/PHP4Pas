/// TPHPLibrary: Pascal event handlers that scripts call as PHP functions.
/// Needs the in-process engine, PHP 8.3+ and the PHP83 ... PHP86 define.
unit PhpExt.Components.Libraries;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.HostModule;

type
  TParamType = (tpString, tpInteger, tpFloat, tpBoolean, tpUnknown);

  TFunctionParam = class(TCollectionItem)
  private
    FName: string;
    FParamType: TParamType;
    FValue: Variant;
  public
    /// The argument of the current call.
    property Value: Variant read FValue write FValue;
  published
    property Name: string read FName write FName;
    property ParamType: TParamType read FParamType write FParamType default tpString;
  end;

  TFunctionParams = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TFunctionParam;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TFunctionParam;
    function ParamByName(const AName: string): TFunctionParam;
    property Items[Index: Integer]: TFunctionParam read GetItem; default;
  end;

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

  TPHPFunctions = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TPHPFunction;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TPHPFunction;
    property Items[Index: Integer]: TPHPFunction read GetItem; default;
  end;

  TPHPLibrary = class(TComponent)
  private
    FLibraryName: string;
    FFunctions: TPHPFunctions;
    procedure SetFunctions(Value: TPHPFunctions);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property LibraryName: string read FLibraryName write FLibraryName;
    property Functions: TPHPFunctions read FFunctions write SetFunctions;
  end;

/// One module holding the functions of all Libraries (a list of TPHPLibrary).
function BuildLibraryModule(Libraries: TList): IPhpHostModule;

implementation

uses
  {$IFNDEF FPC}System.SysUtils, System.Variants{$ELSE}SysUtils, Variants{$ENDIF},
{$IF DEFINED(PHP83) OR DEFINED(PHP84) OR DEFINED(PHP85) OR DEFINED(PHP86)}
  {$DEFINE PHPLIBRARIES}
  PhpExt.Core.Types, PhpExt.Core.Signature, PhpExt.Core.ArgumentList,
  PhpExt.Embed.HostExtension,
{$IFEND}
  PhpExt.Embed.EmbedError;

constructor TFunctionParams.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TFunctionParam);
end;

function TFunctionParams.Add: TFunctionParam;
begin
  Result := TFunctionParam(inherited Add);
end;

function TFunctionParams.GetItem(Index: Integer): TFunctionParam;
begin
  Result := TFunctionParam(inherited GetItem(Index));
end;

function TFunctionParams.ParamByName(const AName: string): TFunctionParam;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    if SameText(Items[I].Name, AName) then
      Exit(Items[I]);
  Result := nil;
end;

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

constructor TPHPFunctions.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TPHPFunction);
end;

function TPHPFunctions.Add: TPHPFunction;
begin
  Result := TPHPFunction(inherited Add);
end;

function TPHPFunctions.GetItem(Index: Integer): TPHPFunction;
begin
  Result := TPHPFunction(inherited GetItem(Index));
end;

{$IFDEF PHPLIBRARIES}
type
  { PHP keeps the callback for the life of the process; the library may not }
  TFunctionProxy = class(TComponent)
  private
    FTarget: TPHPFunction;
    FLibrary: TPHPLibrary;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    function Invoke(const Args: IArgumentList): TPhpValue;
  end;

var
  GProxies: TComponent = nil;

function ToVariant(const Value: TPhpValue; Kind: TParamType): Variant;
var
  Text: string;
begin
  case Value.Kind of
    pvBool: Result := Value.Int <> 0;
    pvInt: Result := Value.Int;
    pvFloat: Result := Value.Float;
    pvString:
    {$IFDEF FPC}
      Result := string(AnsiString(Value.Str));
    {$ELSE}
      Result := UTF8ToString(Value.Str);
    {$ENDIF}
  else
    Result := Null;
  end;
  if VarIsNull(Result) then
    Exit;
  Text := VarToStr(Result);
  case Kind of
    tpString: Result := Text;
    tpInteger:
      if Value.Kind = pvString then
        Result := StrToInt64Def(Text, 0)
      else if Value.Kind = pvFloat then
        Result := Int64(Trunc(Value.Float))
      else
        Result := Value.Int;
    tpFloat:
      if Value.Kind = pvString then
        Result := StrToFloatDef(Text, 0)
      else if Value.Kind <> pvFloat then
        Result := Value.Int + 0.0;
    tpBoolean:
      if Value.Kind = pvString then
        Result := (Text <> '') and (Text <> '0')
      else
        Result := (Value.Int <> 0) or (Value.Float <> 0);
  end;
end;

function FromVariant(const Value: Variant): TPhpValue;
begin
  case VarType(Value) and varTypeMask of
    varEmpty, varNull: Result := TPhpValue.Null;
    varBoolean: Result := TPhpValue.FromBool(Value);
    varSmallint, varInteger, varShortInt, varByte, varWord, varLongWord, varInt64:
      Result := TPhpValue.FromInt(Value);
    varSingle, varDouble, varCurrency, varDate: Result := TPhpValue.FromFloat(Value);
  else
    Result := TPhpValue.FromString(UTF8Encode(VarToStr(Value)));
  end;
end;

procedure TFunctionProxy.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FLibrary) then
  begin
    FLibrary := nil;
    FTarget := nil;
  end;
end;

function TFunctionProxy.Invoke(const Args: IArgumentList): TPhpValue;
var
  I: Integer;
  Returned: Variant;
begin
  if (FTarget = nil) or not Assigned(FTarget.OnExecute) then
    raise EPhpEmbed.Create('The function is no longer available');
  for I := 0 to FTarget.Parameters.Count - 1 do
    FTarget.Parameters[I].Value :=
      ToVariant(Args.Value(I), FTarget.Parameters[I].ParamType);
  Returned := Null;
  FTarget.OnExecute(FTarget, FTarget.Parameters, Returned);
  Result := FromVariant(Returned);
end;

function BuildLibraryModule(Libraries: TList): IPhpHostModule;
var
  Extension: THostExtension;
  Source: TPHPLibrary;
  Target: TPHPFunction;
  Proxy: TFunctionProxy;
  Params: array of TPhpParam;
  L, F, P: Integer;
  Name: string;
begin
  Extension := THostExtension.Create('pas_library');
  Result := Extension;
  for L := 0 to Libraries.Count - 1 do
  begin
    Source := TPHPLibrary(Libraries[L]);
    for F := 0 to Source.Functions.Count - 1 do
    begin
      Target := Source.Functions[F];
      if not Assigned(Target.OnExecute) then
        raise EPhpEmbed.CreateFmt('Function %s has no OnExecute', [Target.FunctionName]);
      SetLength(Params, Target.Parameters.Count);
      for P := 0 to High(Params) do
      begin
        Name := Target.Parameters[P].Name;
        if Name = '' then
          Name := 'arg' + IntToStr(P + 1);
        Params[P] := Param(UTF8Encode(Name), ptMixed);
      end;
      Proxy := TFunctionProxy.Create(GProxies);
      Proxy.FTarget := Target;
      Proxy.FLibrary := Source;
      Source.FreeNotification(Proxy);
      Extension.Definition.Functions.AddEvent(UTF8Encode(Target.FunctionName),
        Params, ptMixed, Proxy.Invoke);
    end;
  end;
end;
{$ELSE}
function BuildLibraryModule(Libraries: TList): IPhpHostModule;
begin
  raise EPhpEmbed.Create('TPHPLibrary needs a build with PHP83, PHP84, PHP85 or PHP86');
end;
{$ENDIF}

constructor TPHPLibrary.Create(AOwner: TComponent);
begin
  inherited;
  FFunctions := TPHPFunctions.Create(Self);
end;

destructor TPHPLibrary.Destroy;
begin
  inherited; { notifies engines and proxies first }
  FFunctions.Free;
end;

procedure TPHPLibrary.SetFunctions(Value: TPHPFunctions);
begin
  FFunctions.Assign(Value);
end;

{$IFDEF PHPLIBRARIES}
initialization
  GProxies := TComponent.Create(nil);

finalization
  GProxies.Free;
{$ENDIF}

end.
