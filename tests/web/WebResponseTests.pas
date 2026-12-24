unit WebResponseTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, WebFixture, PhpExt.Web.Request, PhpExt.Web.Response;

procedure ReturnsStatusAndHeaders;
var
  I: Integer;
  Request: TPhpWebRequest;
  Response: TPhpWebResponse;
begin
  Request := TPhpWebRequest.Create;
  Response := TPhpWebResponse.Create;
  try
    for I := 0 to High(Scripts) do
    begin
      { headers after output, and from a shutdown function after exit }
      Serve(Scripts[I], 'echo "x"; register_shutdown_function(function () {' +
        ' header("X-Late: 1"); }); http_response_code(201);' +
        ' setcookie("c", "v"); exit;', Request, Response);
      CheckEquals(201, Response.StatusCode);
      CheckEquals(RawByteString('x'), Response.Body);
      if Response.HeadersCaptured then
      begin
        Check(HeaderStarting(Response, 'X-Late: 1') <> '', 'late header');
        Check(HeaderStarting(Response, 'Set-Cookie: c=v') <> '', 'cookie');
      end;
      Serve(Scripts[I], 'echo "y";', Request, Response);
      CheckEquals(200, Response.StatusCode);
    end;
  finally
    Response.Free;
    Request.Free;
  end;
end;

procedure FailureIsStatus500;
var
  I: Integer;
  Request: TPhpWebRequest;
  Response: TPhpWebResponse;
begin
  Request := TPhpWebRequest.Create;
  Response := TPhpWebResponse.Create;
  try
    for I := 0 to High(Scripts) do
    begin
      Serve(Scripts[I], 'throw new Exception("boom");', Request, Response);
      CheckEquals(500, Response.StatusCode);
      CheckEquals(1, Length(Response.Errors));
    end;
  finally
    Response.Free;
    Request.Free;
  end;
end;

initialization
  Test('status and headers are returned', ReturnsStatusAndHeaders);
  Test('a failed script answers 500', FailureIsStatus500);

end.
