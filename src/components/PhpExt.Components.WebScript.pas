/// TPhpWebScript answers web requests with a PHP script.
unit PhpExt.Components.WebScript;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.Engine, PhpExt.Web.Request, PhpExt.Web.Response,
  PhpExt.Web.SessionOptions;

type
  TPhpWebScript = class(TComponent)
  private
    FEngine: TPhpEngine;
    FCode: TStrings;
    FFileName: string;
    FSession: TPhpSessionOptions;
    procedure SetEngine(Value: TPhpEngine);
    procedure SetCode(Value: TStrings);
    procedure SetSession(Value: TPhpSessionOptions);
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// May be called from web server threads when Engine is Threaded or uses
    /// the process backend. Do not change properties while requests run.
    procedure Execute(Request: TPhpWebRequest; Response: TPhpWebResponse);
  published
    property Engine: TPhpEngine read FEngine write SetEngine;
    /// Takes precedence over Code.
    property FileName: string read FFileName write FFileName;
    property Code: TStrings read FCode write SetCode;
    property Session: TPhpSessionOptions read FSession write SetSession;
  end;

implementation

uses
  PhpExt.Embed.EmbedError, PhpExt.Web.Runner, PhpExt.Web.Text;

constructor TPhpWebScript.Create(AOwner: TComponent);
begin
  inherited;
  FCode := TStringList.Create;
  FSession := TPhpSessionOptions.Create;
end;

destructor TPhpWebScript.Destroy;
begin
  FSession.Free;
  FCode.Free;
  inherited;
end;

procedure TPhpWebScript.SetEngine(Value: TPhpEngine);
begin
  if FEngine = Value then
    Exit;
  if FEngine <> nil then
    FEngine.RemoveFreeNotification(Self);
  FEngine := Value;
  if FEngine <> nil then
    FEngine.FreeNotification(Self);
end;

procedure TPhpWebScript.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FEngine) then
    FEngine := nil;
end;

procedure TPhpWebScript.SetCode(Value: TStrings);
begin
  FCode.Assign(Value);
end;

procedure TPhpWebScript.SetSession(Value: TPhpSessionOptions);
begin
  FSession.Assign(Value);
end;

procedure TPhpWebScript.Execute(Request: TPhpWebRequest; Response: TPhpWebResponse);
begin
  if (FEngine = nil) or not FEngine.Active then
    raise EPhpEmbed.Create('An active TPhpEngine is required');
  if FFileName <> '' then
    RunWebFile(FEngine.Runtime, FFileName, Request, Response, FSession)
  else
    RunWebCode(FEngine.Runtime, ToPhpBytes(FCode.Text), Request, Response, FSession);
end;

end.
