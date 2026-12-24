unit WebSessionTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, WebFixture, PhpExt.Web.Request, PhpExt.Web.Response;

const
  Count = 'session_start(); $_SESSION["n"] = ($_SESSION["n"] ?? 0) + 1; echo $_SESSION["n"];';
  Prefix = 'Set-Cookie: PHPSESSID=';

function SessionPair(Response: TPhpWebResponse): string;
var
  Header: string;
begin
  Header := HeaderStarting(Response, Prefix);
  Check(Header <> '', 'no session cookie');
  Result := Copy(Header, Length('Set-Cookie: ') + 1, Pos(';', Header) - Length('Set-Cookie: ') - 1);
end;

procedure KeepsSessions;
var
  I: Integer;
  Request: TPhpWebRequest;
  Response: TPhpWebResponse;
  Cookie: string;
begin
  for I := 0 to High(Scripts) do
  begin
    Request := TPhpWebRequest.Create;
    Response := TPhpWebResponse.Create;
    try
      Serve(Scripts[I], Count, Request, Response);
      CheckEquals(RawByteString('1'), Response.Body);
      Cookie := SessionPair(Response);
      Check(Pos('HttpOnly', HeaderStarting(Response, Prefix)) > 0, 'not HttpOnly');
      Check(Pos('SameSite=Lax', HeaderStarting(Response, Prefix)) > 0, 'no SameSite');
      Request.AddHeader('Cookie', Cookie);
      Serve(Scripts[I], Count, Request, Response);
      CheckEquals(RawByteString('2'), Response.Body);
      Check(HeaderStarting(Response, Prefix) = '', 'cookie sent again');
      Serve(Scripts[I], 'session_start(); session_destroy();', Request, Response);
      Serve(Scripts[I], Count, Request, Response);
      CheckEquals(RawByteString('1'), Response.Body);
    finally
      Response.Free;
      Request.Free;
    end;
  end;
end;

procedure RefusesUnknownIds;
var
  I: Integer;
  Request: TPhpWebRequest;
  Response: TPhpWebResponse;
begin
  for I := 0 to High(Scripts) do
  begin
    Request := TPhpWebRequest.Create;
    Response := TPhpWebResponse.Create;
    try
      Request.AddHeader('Cookie', 'PHPSESSID=chosenbyattacker0000000000');
      Serve(Scripts[I], Count, Request, Response);
      Check(SessionPair(Response) <> 'PHPSESSID=chosenbyattacker0000000000', 'fixation');
    finally
      Response.Free;
      Request.Free;
    end;
  end;
end;

initialization
  Test('a session lasts across requests', KeepsSessions);
  Test('an unknown session id is replaced', RefusesUnknownIds);

end.
