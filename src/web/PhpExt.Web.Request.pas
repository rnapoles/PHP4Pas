/// One HTTP request, as received by the application's web server.
unit PhpExt.Web.Request;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF};

const
  MaxRequestBodyBytes = 4 * 1024 * 1024;

type
  TPhpWebRequest = class
  private
    FMethod, FProtocol, FRemoteAddress, FServerName: string;
    FUrl, FBody: RawByteString;
    FServerPort: Integer;
    FHttps: Boolean;
    FHeaders: TStrings;
  public
    constructor Create;
    destructor Destroy; override;
    procedure AddHeader(const Name, Value: string);
    property Method: string read FMethod write FMethod;
    /// Path and query string, still percent encoded: /page?id=1
    property Url: RawByteString read FUrl write FUrl;
    property Protocol: string read FProtocol write FProtocol;
    property RemoteAddress: string read FRemoteAddress write FRemoteAddress;
    property ServerName: string read FServerName write FServerName;
    property ServerPort: Integer read FServerPort write FServerPort;
    property Https: Boolean read FHttps write FHttps;
    /// "Name: value" lines, including Cookie and Content-Type.
    property Headers: TStrings read FHeaders;
    property Body: RawByteString read FBody write FBody;
  end;

implementation

constructor TPhpWebRequest.Create;
begin
  inherited;
  FHeaders := TStringList.Create;
  FMethod := 'GET';
  FUrl := '/';
  FProtocol := 'HTTP/1.1';
  FRemoteAddress := '127.0.0.1';
  FServerName := 'localhost';
  FServerPort := 80;
end;

destructor TPhpWebRequest.Destroy;
begin
  FHeaders.Free;
  inherited;
end;

procedure TPhpWebRequest.AddHeader(const Name, Value: string);
begin
  FHeaders.Add(Name + ': ' + Value);
end;

end.
