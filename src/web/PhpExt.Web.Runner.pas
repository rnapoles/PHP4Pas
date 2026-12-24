/// Runs a PHP script for one web request.
unit PhpExt.Web.Runner;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Embed.PhpRuntime,
  PhpExt.Web.Request, PhpExt.Web.Response, PhpExt.Web.SessionOptions;

/// ScriptFile is run in its own directory. Response is cleared first.
procedure RunWebFile(const Runtime: IPhpRuntime; const ScriptFile: string;
  Request: TPhpWebRequest; Response: TPhpWebResponse;
  Session: TPhpSessionOptions = nil);

/// Code is a complete PHP script, including its opening tag.
procedure RunWebCode(const Runtime: IPhpRuntime; const Code: RawByteString;
  Request: TPhpWebRequest; Response: TPhpWebResponse;
  Session: TPhpSessionOptions = nil);

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Embed.Contracts, PhpExt.Embed.Script, PhpExt.Embed.TempFile,
  PhpExt.Embed.EmbedError, PhpExt.Web.Prelude, PhpExt.Web.Report,
  PhpExt.Web.Text;

procedure Run(const Runtime: IPhpRuntime; const ScriptFile, ScriptName: string;
  ChangeDirectory: Boolean; Request: TPhpWebRequest; Response: TPhpWebResponse;
  Session: TPhpSessionOptions);
var
  ReportFile: string;
  Prelude: RawByteString;
  Outcome: TPhpRunResult;
begin
  ReportFile := CreatePrivateFile('');
  try
    Prelude := BuildWebPrelude(Request, Session, ToPhpBytes(ScriptName),
      ToPhpBytes(ScriptFile), ToPhpBytes(ReportFile));
    if ChangeDirectory then
      Prelude := Prelude + 'chdir(' +
        PhpStringLiteral(ToPhpBytes(ExtractFileDir(ScriptFile))) + ');' + #10;
    Outcome := RunScriptFile(Runtime, ScriptFile, nil, Prelude);
    ApplyWebReport(ReportFile, Response);
    Response.Body := Outcome.Output;
    Response.Errors := Outcome.Errors;
    Response.Succeeded := Outcome.Success;
    if not Outcome.Success and (Response.StatusCode < 400) then
      Response.StatusCode := 500;
  finally
    DeleteFile(ReportFile);
  end;
end;

procedure CheckArguments(Request: TPhpWebRequest; Response: TPhpWebResponse);
begin
  if (Request = nil) or (Response = nil) then
    raise EPhpEmbed.Create('A request and a response are required');
  Response.Clear;
end;

procedure RunWebFile(const Runtime: IPhpRuntime; const ScriptFile: string;
  Request: TPhpWebRequest; Response: TPhpWebResponse; Session: TPhpSessionOptions);
var
  FullName: string;
begin
  CheckArguments(Request, Response);
  FullName := ExpandFileName(ScriptFile);
  if not FileExists(FullName) then
    raise EPhpEmbed.Create('The script file does not exist');
  Run(Runtime, FullName, '/' + ExtractFileName(FullName), True, Request,
    Response, Session);
end;

procedure RunWebCode(const Runtime: IPhpRuntime; const Code: RawByteString;
  Request: TPhpWebRequest; Response: TPhpWebResponse; Session: TPhpSessionOptions);
var
  UserFile: string;
begin
  CheckArguments(Request, Response);
  if Length(Code) > MaxScriptBytes then
    raise EPhpEmbed.Create('Script is too large');
  UserFile := CreatePrivateFile(Code);
  try
    Run(Runtime, UserFile, '/script.php', False, Request, Response, Session);
  finally
    DeleteFile(UserFile);
  end;
end;

end.
