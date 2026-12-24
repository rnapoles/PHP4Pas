unit WebRequestTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, WebFixture, PhpExt.Web.Request, PhpExt.Web.Response;

procedure ForAll(const Code: string; Request: TPhpWebRequest;
  const Expected: RawByteString);
var
  I: Integer;
  Response: TPhpWebResponse;
begin
  Response := TPhpWebResponse.Create;
  try
    for I := 0 to High(Scripts) do
    begin
      Serve(Scripts[I], Code, Request, Response);
      Check(Response.Body = Expected, 'got ' + string(Response.Body));
      Check(Response.Succeeded, 'script failed');
    end;
  finally
    Response.Free;
    Request.Free;
  end;
end;

procedure FillsGetAndPost;
var
  Request: TPhpWebRequest;
begin
  Request := TPhpWebRequest.Create;
  Request.Method := 'post';
  Request.Url := '/x?a=1&list[]=2&list[]=3';
  Request.AddHeader('Content-Type', 'application/x-www-form-urlencoded; charset=UTF-8');
  Request.Body := 'name=Ana+Mar%C3%ADa';
  ForAll('echo $_GET["a"], array_sum($_GET["list"]), $_POST["name"], $_REQUEST["a"];',
    Request, '15Ana Mar'#$C3#$AD'a1');
end;

procedure FillsCookiesAndServer;
var
  Request: TPhpWebRequest;
begin
  Request := TPhpWebRequest.Create;
  Request.AddHeader('Cookie', 'theme=dark%20blue; theme=other; a+b=c+d');
  Request.AddHeader('X-Token', ''');exit;//');
  Request.AddHeader('Proxy', 'evil');
  ForAll('echo $_COOKIE["theme"], "|", $_COOKIE["a+b"], "|", $_SERVER["HTTP_X_TOKEN"],' +
    ' "|", $_SERVER["REQUEST_METHOD"], isset($_SERVER["HTTP_PROXY"]) ? "P" : "";',
    Request, 'dark blue|c+d|'');exit;//|GET');
end;

procedure KeepsRawBody;
var
  Request: TPhpWebRequest;
begin
  Request := TPhpWebRequest.Create;
  Request.Method := 'PUT';
  Request.AddHeader('Content-Type', 'application/json');
  Request.Body := '{"n":7}';
  ForAll('echo json_decode(PhpDelphiRequest::body())->n, count($_POST);', Request, '70');
end;

initialization
  Test('GET and POST are filled', FillsGetAndPost);
  Test('cookies and server values are filled', FillsCookiesAndServer);
  Test('the raw body is available', KeepsRawBody);

end.
