/// The callback PHP keeps; it survives the library it forwards to.
unit PhpExt.Components.FunctionProxy;

{$I ../PhpExt.inc}

{$IF DEFINED(PHP83) OR DEFINED(PHP84) OR DEFINED(PHP85) OR DEFINED(PHP86)}
  {$DEFINE PHPLIBRARIES}
{$IFEND}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Core.Types, PhpExt.Core.ArgumentList,
  PhpExt.Components.PhpLibrary, PhpExt.Components.PhpFunction;

{$IFDEF PHPLIBRARIES}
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
  PhpExt.Components.VariantValues, PhpExt.Embed.EmbedError;

{$IFDEF PHPLIBRARIES}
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
{$ENDIF}

end.
