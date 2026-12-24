/// TPhpScript runs source text on a TPhpEngine.
unit PhpExt.Components.Script;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Contracts, PhpExt.Embed.Errors, PhpExt.Components.Engine;

type
  TPhpScript = class(TComponent)
  private
    FEngine: TPhpEngine;
    FCode, FVariables: TStrings;
    FRawOutput: RawByteString;
    FErrors: TPhpErrors;
    FSucceeded: Boolean;
    FOnExecuted: TNotifyEvent;
    procedure SetEngine(Value: TPhpEngine);
    procedure SetCode(Value: TStrings);
    procedure SetVariables(Value: TStrings);
    function GetOutput: string;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Execute;
    /// Compiles Code without running it; messages are in Output.
    function CheckSyntax: Boolean;
    property RawOutput: RawByteString read FRawOutput;
    property Output: string read GetOutput;
    property Succeeded: Boolean read FSucceeded;
    /// Of the last Execute or CheckSyntax, in the order they occurred.
    property Errors: TPhpErrors read FErrors;
  published
    property Engine: TPhpEngine read FEngine write SetEngine;
    property Code: TStrings read FCode write SetCode;
    property Variables: TStrings read FVariables write SetVariables;
    property OnExecuted: TNotifyEvent read FOnExecuted write FOnExecuted;
  end;


implementation

uses
  PhpExt.Embed.Script, PhpExt.Embed.EmbedError;

constructor TPhpScript.Create(AOwner: TComponent);
begin
  inherited;
  FCode := TStringList.Create;
  FVariables := TStringList.Create;
end;

destructor TPhpScript.Destroy;
begin
  FVariables.Free;
  FCode.Free;
  inherited;
end;

procedure TPhpScript.SetEngine(Value: TPhpEngine);
begin
  if FEngine = Value then
    Exit;
  if FEngine <> nil then
    FEngine.RemoveFreeNotification(Self);
  FEngine := Value;
  if FEngine <> nil then
    FEngine.FreeNotification(Self);
end;

procedure TPhpScript.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FEngine) then
    FEngine := nil;
end;

procedure TPhpScript.SetCode(Value: TStrings);
begin
  FCode.Assign(Value);
end;

procedure TPhpScript.SetVariables(Value: TStrings);
begin
  FVariables.Assign(Value);
end;

function TPhpScript.GetOutput: string;
begin
{$IFDEF FPC}
  Result := string(AnsiString(FRawOutput)); { LCL strings are UTF-8 }
{$ELSE}
  Result := UTF8ToString(FRawOutput);
{$ENDIF}
end;

function TPhpScript.CheckSyntax: Boolean;
var
  Outcome: TPhpRunResult;
begin
  if (FEngine = nil) or not FEngine.Active then
    raise EPhpEmbed.Create('An active TPhpEngine is required');
  Outcome := CheckScript(FEngine.Runtime, UTF8Encode(FCode.Text));
  FRawOutput := Outcome.Output;
  FErrors := Outcome.Errors;
  FSucceeded := Outcome.Success;
  Result := Outcome.Success;
end;

procedure TPhpScript.Execute;
var
  Outcome: TPhpRunResult;
begin
  if (FEngine = nil) or not FEngine.Active then
    raise EPhpEmbed.Create('An active TPhpEngine is required');
  Outcome := RunScript(FEngine.Runtime, UTF8Encode(FCode.Text), FVariables);
  FRawOutput := Outcome.Output;
  FErrors := Outcome.Errors;
  FSucceeded := Outcome.Success;
  if Assigned(FOnExecuted) then
    FOnExecuted(Self);
end;

end.
