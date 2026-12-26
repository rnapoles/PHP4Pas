/// The callback PHP keeps; it survives the library it forwards to.
unit PhpExt.Components.FunctionProxy;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Core.Types, PhpExt.Core.ArgumentList,
  PhpExt.Components.PhpLibrary, PhpExt.Components.PhpFunction;

{$IFDEF PHPHOSTFUNCTIONS}
type
  TFunctionProxy = class(TComponent)
  private
    FTarget: TPHPFunction;
    FLibrary: TPHPLibrary;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent; ALibrary: TPHPLibrary;
      ATarget: TPHPFunction); reintroduce;
    function Invoke(const Args: IArgumentList): TPhpValue;
  end;
{$ENDIF}

implementation

uses
  {$IFNDEF FPC}System.Variants{$ELSE}Variants{$ENDIF},
  PhpExt.Components.VariantValues, PhpExt.Components.ArgumentBinder,
  PhpExt.Components.FunctionParams,
  PhpExt.Embed.EmbedError;

{$IFDEF PHPHOSTFUNCTIONS}
constructor TFunctionProxy.Create(AOwner: TComponent; ALibrary: TPHPLibrary;
  ATarget: TPHPFunction);
begin
  inherited Create(AOwner);
  FTarget := ATarget;
  FLibrary := ALibrary;
  ALibrary.FreeNotification(Self);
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
  Returned: Variant;
  Params: TFunctionParams;
begin
  if (FTarget = nil) or not Assigned(FTarget.OnExecute) then
    raise EPhpEmbed.Create('The function is no longer available');
  Params := CreateCallParams(FTarget.Parameters, Args);
  try
    Returned := Null;
    FTarget.OnExecute(FTarget, Params, Returned);
    Result := FromVariant(Returned);
  finally
    Params.Free;
  end;
end;
{$ENDIF}

end.
