/// The PHP side of a web request: fills the superglobals and reports the
/// status and headers. Userland code only.
unit PhpExt.Web.Prelude;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Web.Request, PhpExt.Web.SessionOptions;

/// Code that runs before the script. ReportFile receives status and headers.
function BuildWebPrelude(Request: TPhpWebRequest; Session: TPhpSessionOptions;
  const ScriptName, ScriptFile, ReportFile: RawByteString): RawByteString;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Embed.Script, PhpExt.Embed.EmbedError, PhpExt.Web.Text;

const
  RequestClass: RawByteString =
    'final class PhpDelphiRequest {'#10 +
    '  private static string $body = '''';'#10 +
    '  private static string $report = '''';'#10 +
    '  private static array $cookies = [];'#10 +
    '  /** The request body; php://input is empty in an embedded engine. */'#10 +
    '  public static function body(): string { return self::$body; }'#10 +
    '  public static function install(array $server, array $headers, string $body,'#10 +
    '      array $session, string $report): void {'#10 +
    '    self::$body = $body;'#10 +
    '    self::$report = $report;'#10 +
    '    ob_start();'#10 +
    '    http_response_code(200); /* an embedded engine keeps the previous one */'#10 +
    '    foreach (array_keys($_SERVER) as $key) {'#10 +
    '      if (strncmp((string)$key, ''HTTP_'', 5) === 0) { unset($_SERVER[$key]); }'#10 +
    '    }'#10 +
    '    unset($_SERVER[''CONTENT_TYPE''], $_SERVER[''CONTENT_LENGTH''], $_SERVER[''HTTPS'']);'#10 +
    '    foreach ($server as $key => $value) { $_SERVER[$key] = $value; }'#10 +
    '    $cookies = [];'#10 +
    '    foreach ($headers as [$name, $value]) {'#10 +
    '      if (strpos($name, ''_'') !== false) { continue; }'#10 +
    '      $key = strtoupper(str_replace(''-'', ''_'', $name));'#10 +
    '      if ($key === ''PROXY'') { continue; }'#10 +
    '      if ($key === ''COOKIE'') { $cookies[] = $value; }'#10 +
    '      if ($key !== ''CONTENT_TYPE'' && $key !== ''CONTENT_LENGTH'') { $key = ''HTTP_'' . $key; }'#10 +
    '      $_SERVER[$key] = isset($_SERVER[$key]) ? $_SERVER[$key] . '', '' . $value : $value;'#10 +
    '    }'#10 +
    '    $_GET = $_POST = $_COOKIE = $_FILES = [];'#10 +
    '    parse_str($_SERVER[''QUERY_STRING''], $_GET);'#10 +
    '    $type = strtolower(trim(explode('';'', $_SERVER[''CONTENT_TYPE''] ?? '''')[0]));'#10 +
    '    if ($_SERVER[''REQUEST_METHOD''] === ''POST'' && $type === ''application/x-www-form-urlencoded'') {'#10 +
    '      parse_str($body, $_POST);'#10 +
    '    }'#10 +
    '    foreach (explode('';'', implode('';'', $cookies)) as $pair) {'#10 +
    '      $parts = explode(''='', ltrim($pair), 2);'#10 +
    '      if ($parts[0] === '''') { continue; }'#10 +
    '      $name = strtr($parts[0], '' .['', ''___'');'#10 +
    '      if ($name !== $parts[0] && strncmp($name, ''__'', 2) === 0) { continue; }'#10 +
    '      if (!isset($_COOKIE[$name])) { $_COOKIE[$name] = rawurldecode($parts[1] ?? ''''); }'#10 +
    '    }'#10 +
    '    $_REQUEST = array_merge($_GET, $_POST);'#10 +
    '    self::$cookies = $_COOKIE;'#10 +
    '    if ($session !== [] && function_exists(''session_name'')) { self::session($session); }'#10 +
    '    register_shutdown_function([self::class, ''finish'']);'#10 +
    '  }'#10 +
    '  private static function session(array $options): void {'#10 +
    '    /* never accept an id that the client chose */'#10 +
    '    if (ini_get(''session.use_strict_mode'') !== ''1'''#10 +
    '        && (!function_exists(''ini_set'') || ini_set(''session.use_strict_mode'', ''1'') === false)) {'#10 +
    '      throw new RuntimeException(''Sessions need session.use_strict_mode=1'');'#10 +
    '    }'#10 +
    '    session_name($options[''name'']);'#10 +
    '    if (isset($options[''save_path''])) { session_save_path($options[''save_path'']); }'#10 +
    '    session_set_cookie_params(['#10 +
    '      ''path'' => $options[''path''], ''lifetime'' => (int)$options[''lifetime''],'#10 +
    '      ''secure'' => (bool)$options[''secure''], ''httponly'' => (bool)$options[''httponly''],'#10 +
    '      ''samesite'' => $options[''samesite'']]);'#10 +
    '  }'#10 +
    '  /* Queued again, so that it runs after the script''s own shutdown functions. */'#10 +
    '  public static function finish(): void {'#10 +
    '    register_shutdown_function([self::class, ''report'']);'#10 +
    '  }'#10 +
    '  public static function report(): void {'#10 +
    '    $status = http_response_code();'#10 +
    '    $lines = ''S'' . (is_int($status) ? $status : 200) . "\n";'#10 +
    '    if (PHP_SAPI !== ''cli'') { $lines .= "C\n"; }'#10 +
    '    foreach (headers_list() as $header) { $lines .= ''H'' . base64_encode($header) . "\n"; }'#10 +
    '    /* the command line program dropped PHP''s own session cookie */'#10 +
    '    if (PHP_SAPI === ''cli'') {'#10 +
    '      $cookie = self::sessionCookie();'#10 +
    '      if ($cookie !== '''') { $lines .= ''H'' . base64_encode($cookie) . "\n"; }'#10 +
    '    }'#10 +
    '    file_put_contents(self::$report, $lines);'#10 +
    '  }'#10 +
    '  private static function sessionCookie(): string {'#10 +
    '    if (!function_exists(''session_id'')) { return ''''; }'#10 +
    '    $id = (string)session_id();'#10 +
    '    if ($id === (self::$cookies[session_name()] ?? '''')) { return ''''; }'#10 +
    '    if (!preg_match(''/^[A-Za-z0-9,-]{1,256}$/D'', $id)) { return ''''; }'#10 +
    '    $p = session_get_cookie_params();'#10 +
    '    $cookie = ''Set-Cookie: '' . session_name() . ''='' . $id . ''; Path='' . ($p[''path''] ?: ''/'');'#10 +
    '    if ($p[''domain''] !== '''') { $cookie .= ''; Domain='' . $p[''domain'']; }'#10 +
    '    if ($p[''lifetime''] > 0) { $cookie .= ''; Max-Age='' . (int)$p[''lifetime'']; }'#10 +
    '    if ($p[''secure'']) { $cookie .= ''; Secure''; }'#10 +
    '    if ($p[''httponly'']) { $cookie .= ''; HttpOnly''; }'#10 +
    '    if (!empty($p[''samesite''])) { $cookie .= ''; SameSite='' . $p[''samesite'']; }'#10 +
    '    return $cookie;'#10 +
    '  }'#10 +
    '}'#10;

function Pair(const Key, Value: RawByteString): RawByteString;
begin
  Result := PhpStringLiteral(Key) + ' => ' + PhpStringLiteral(Value) + ', ';
end;

function ServerArray(Request: TPhpWebRequest;
  const ScriptName, ScriptFile: RawByteString): RawByteString;
var
  Query: Integer;
  QueryString: RawByteString;
begin
  QueryString := '';
  Query := Pos('?', string(Request.Url));
  if Query > 0 then
    QueryString := Copy(Request.Url, Query + 1, MaxInt);
  Result := '[' +
    Pair('REQUEST_METHOD', ToPhpBytes(UpperCase(Request.Method))) +
    Pair('REQUEST_URI', Request.Url) +
    Pair('QUERY_STRING', QueryString) +
    Pair('SERVER_PROTOCOL', ToPhpBytes(Request.Protocol)) +
    Pair('REMOTE_ADDR', ToPhpBytes(Request.RemoteAddress)) +
    Pair('SERVER_NAME', ToPhpBytes(Request.ServerName)) +
    Pair('SERVER_PORT', ToPhpBytes(IntToStr(Request.ServerPort))) +
    Pair('SCRIPT_NAME', ScriptName) +
    Pair('PHP_SELF', ScriptName) +
    Pair('SCRIPT_FILENAME', ScriptFile) +
    Pair('CONTENT_LENGTH', ToPhpBytes(IntToStr(Length(Request.Body))));
  if Request.Https then
    Result := Result + Pair('HTTPS', 'on');
  Result := Result + ']';
end;

function HeaderArray(Request: TPhpWebRequest): RawByteString;
var
  I, Split: Integer;
  Line: string;
begin
  Result := '[';
  for I := 0 to Request.Headers.Count - 1 do
  begin
    Line := Request.Headers[I];
    Split := Pos(':', Line);
    if Split < 2 then
      raise EPhpEmbed.CreateFmt('Invalid request header on line %d', [I + 1]);
    Result := Result + '[' +
      PhpStringLiteral(ToPhpBytes(Trim(Copy(Line, 1, Split - 1)))) + ', ' +
      PhpStringLiteral(ToPhpBytes(Trim(Copy(Line, Split + 1, MaxInt)))) + '], ';
  end;
  Result := Result + ']';
end;

function SessionArray(Session: TPhpSessionOptions; Https: Boolean): RawByteString;
const
  Flags: array[Boolean] of RawByteString = ('0', '1');
begin
  if (Session = nil) or not Session.Enabled then
    Exit('[]');
  Result := '[' +
    Pair('name', ToPhpBytes(Session.Name)) +
    Pair('path', ToPhpBytes(Session.CookiePath)) +
    Pair('lifetime', ToPhpBytes(IntToStr(Session.CookieLifetime))) +
    { a cookie issued over HTTPS must never travel over HTTP }
    Pair('secure', Flags[Session.CookieSecure or Https]) +
    Pair('httponly', Flags[Session.CookieHttpOnly]) +
    Pair('samesite', ToPhpBytes(Session.CookieSameSite));
  if Session.SavePath <> '' then
    Result := Result + Pair('save_path', ToPhpBytes(Session.SavePath));
  Result := Result + ']';
end;

function BuildWebPrelude(Request: TPhpWebRequest; Session: TPhpSessionOptions;
  const ScriptName, ScriptFile, ReportFile: RawByteString): RawByteString;
begin
  if Length(Request.Body) > MaxRequestBodyBytes then
    raise EPhpEmbed.Create('The request body is too large');
  Result := RequestClass + 'PhpDelphiRequest::install(' +
    ServerArray(Request, ScriptName, ScriptFile) + ', ' +
    HeaderArray(Request) + ', ' +
    PhpStringLiteral(Request.Body) + ', ' +
    SessionArray(Session, Request.Https) + ', ' +
    PhpStringLiteral(ReportFile) + ');' + #10;
end;

end.
