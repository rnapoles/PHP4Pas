/// What the script answered; the web server sends it to the client.
unit PhpExt.Web.Response;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Errors;

type
  TPhpWebResponse = class
  private
    FStatusCode: Integer;
    FHeaders: TStrings;
    FBody: RawByteString;
    FErrors: TPhpErrors;
    FSucceeded, FHeadersCaptured: Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Clear;
    property StatusCode: Integer read FStatusCode write FStatusCode;
    /// "Name: value" lines; Set-Cookie may occur several times.
    property Headers: TStrings read FHeaders;
    property Body: RawByteString read FBody write FBody;
    property Errors: TPhpErrors read FErrors write FErrors;
    property Succeeded: Boolean read FSucceeded write FSucceeded;
    /// False with the process backend: the PHP command line program discards
    /// header() and setcookie(). The status and a new session cookie still arrive.
    property HeadersCaptured: Boolean read FHeadersCaptured write FHeadersCaptured;
  end;

implementation

constructor TPhpWebResponse.Create;
begin
  inherited;
  FHeaders := TStringList.Create;
  Clear;
end;

destructor TPhpWebResponse.Destroy;
begin
  FHeaders.Free;
  inherited;
end;

procedure TPhpWebResponse.Clear;
begin
  FStatusCode := 200;
  FHeaders.Clear;
  FBody := '';
  FErrors := nil;
  FSucceeded := False;
  FHeadersCaptured := False;
end;

end.
