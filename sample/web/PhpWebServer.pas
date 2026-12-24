/// Passes FCL web server requests to TPhpWebScript.
unit PhpWebServer;

{$I ../../src/PhpExt.inc}

interface

uses
  Classes, fphttpserver,
  PhpExt.Components.Engine, PhpExt.Components.WebScript;

type
  TPhpWebServer = class
  private
    FServer: TFPHTTPServer;
    FEngine: TPhpEngine;
    FScript: TPhpWebScript;
    procedure HandleRequest(Sender: TObject;
      var Incoming: TFPHTTPConnectionRequest;
      var Outgoing: TFPHTTPConnectionResponse);
  public
    constructor Create(const LibraryPath, ScriptFile: string; Port: Word);
    destructor Destroy; override;
    /// Blocks while serving.
    procedure Run;
  end;

implementation

uses
  SysUtils, httpdefs, PhpExt.Web.Request, PhpExt.Web.Response;

constructor TPhpWebServer.Create(const LibraryPath, ScriptFile: string; Port: Word);
begin
  inherited Create;
  FEngine := TPhpEngine.Create(nil);
  FEngine.LibraryPath := LibraryPath;
  FEngine.Threaded := True; { server threads share the one PHP thread }
  FEngine.TimeoutSeconds := 30;
  FEngine.Active := True;
  FScript := TPhpWebScript.Create(nil);
  FScript.Engine := FEngine;
  FScript.FileName := ScriptFile;
  FServer := TFPHTTPServer.Create(nil);
  FServer.Port := Port;
  FServer.Threaded := True;
  FServer.OnRequest := HandleRequest;
end;

destructor TPhpWebServer.Destroy;
begin
  FServer.Free;
  FScript.Free;
  FEngine.Free;
  inherited;
end;

procedure TPhpWebServer.Run;
begin
  WriteLn('Listening on all interfaces, port ', FServer.Port);
  FServer.Active := True;
end;

procedure TPhpWebServer.HandleRequest(Sender: TObject;
  var Incoming: TFPHTTPConnectionRequest;
  var Outgoing: TFPHTTPConnectionResponse);

  procedure CopyHeader(Request: TPhpWebRequest; const Name, Value: string);
  begin
    if Value <> '' then
      Request.AddHeader(Name, Value);
  end;

var
  Request: TPhpWebRequest;
  Response: TPhpWebResponse;
  I, Split: Integer;
  Line: string;
begin
  Request := TPhpWebRequest.Create;
  Response := TPhpWebResponse.Create;
  try
    Request.Method := Incoming.Method;
    Request.Url := Incoming.URL;
    Request.RemoteAddress := Incoming.RemoteAddress;
    Request.ServerPort := FServer.Port;
    Request.Body := Incoming.Content;
    { THTTPHeader lists known headers as properties, others as custom }
    CopyHeader(Request, 'Host', Incoming.Host);
    CopyHeader(Request, 'Cookie', Incoming.Cookie);
    CopyHeader(Request, 'Content-Type', Incoming.ContentType);
    CopyHeader(Request, 'User-Agent', Incoming.UserAgent);
    CopyHeader(Request, 'Accept', Incoming.Accept);
    CopyHeader(Request, 'Authorization', Incoming.Authorization);
    for I := 0 to Incoming.CustomHeaders.Count - 1 do
      Request.AddHeader(Incoming.CustomHeaders.Names[I],
        Incoming.CustomHeaders.ValueFromIndex[I]);

    FScript.Execute(Request, Response);
    for I := 0 to High(Response.Errors) do
      WriteLn(StdErr, Response.Errors[I].TypeName, ': ', Response.Errors[I].Message,
        ' (line ', Response.Errors[I].Line, ')');

    Outgoing.Code := Response.StatusCode;
    for I := 0 to Response.Headers.Count - 1 do
    begin
      Line := Response.Headers[I];
      Split := Pos(':', Line);
      if SameText(System.Copy(Line, 1, Split - 1), 'Content-Type') then
        Outgoing.ContentType := Trim(System.Copy(Line, Split + 1, MaxInt))
      else
        { Add keeps repeated Set-Cookie headers }
        Outgoing.CustomHeaders.Add(System.Copy(Line, 1, Split - 1) + '=' +
          Trim(System.Copy(Line, Split + 1, MaxInt)));
    end;
    Outgoing.ContentStream := TStringStream.Create(Response.Body);
    Outgoing.FreeContentStream := True;
  finally
    Response.Free;
    Request.Free;
  end;
end;

end.
