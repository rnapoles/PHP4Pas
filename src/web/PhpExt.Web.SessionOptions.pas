/// How PHP sessions and their cookie behave. Start them with session_start().
unit PhpExt.Web.SessionOptions;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF};

type
  TPhpSessionOptions = class(TPersistent)
  private
    FEnabled, FCookieSecure, FCookieHttpOnly: Boolean;
    FName, FSavePath, FCookiePath, FCookieSameSite: string;
    FCookieLifetime: Integer;
  public
    constructor Create;
    procedure Assign(Source: TPersistent); override;
  published
    property Enabled: Boolean read FEnabled write FEnabled default True;
    property Name: string read FName write FName;
    /// Empty uses PHP's default. Use a directory private to your server.
    property SavePath: string read FSavePath write FSavePath;
    property CookiePath: string read FCookiePath write FCookiePath;
    /// Seconds; 0 ends with the browser session.
    property CookieLifetime: Integer read FCookieLifetime write FCookieLifetime default 0;
    /// Set True when serving HTTPS.
    property CookieSecure: Boolean read FCookieSecure write FCookieSecure default False;
    property CookieHttpOnly: Boolean read FCookieHttpOnly write FCookieHttpOnly default True;
    property CookieSameSite: string read FCookieSameSite write FCookieSameSite;
  end;

implementation

constructor TPhpSessionOptions.Create;
begin
  inherited;
  FEnabled := True;
  FName := 'PHPSESSID';
  FCookiePath := '/';
  FCookieHttpOnly := True;
  FCookieSameSite := 'Lax';
end;

procedure TPhpSessionOptions.Assign(Source: TPersistent);
var
  Other: TPhpSessionOptions;
begin
  if not (Source is TPhpSessionOptions) then
  begin
    inherited;
    Exit;
  end;
  Other := TPhpSessionOptions(Source);
  FEnabled := Other.Enabled;
  FName := Other.Name;
  FSavePath := Other.SavePath;
  FCookiePath := Other.CookiePath;
  FCookieLifetime := Other.CookieLifetime;
  FCookieSecure := Other.CookieSecure;
  FCookieHttpOnly := Other.CookieHttpOnly;
  FCookieSameSite := Other.CookieSameSite;
end;

end.
