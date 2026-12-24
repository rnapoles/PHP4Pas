program webserver;

{ Embeds PHP in an FCL web server. Every URL runs public/index.php.
  Usage: webserver <libphp.so | php8.dll> [port] }

{$I ../../src/PhpExt.inc}
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  SysUtils,
  PhpWebServer in 'PhpWebServer.pas';

var
  Server: TPhpWebServer;
begin
  Server := TPhpWebServer.Create(ParamStr(1),
    ExtractFilePath(ParamStr(0)) + '../../../sample/web/public/index.php',
    StrToIntDef(ParamStr(2), 8080));
  try
    Server.Run;
  finally
    Server.Free;
  end;
end.
