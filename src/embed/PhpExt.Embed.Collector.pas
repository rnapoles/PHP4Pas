/// The PHP side of error collection. It uses only userland functions, so it
/// works with every backend and PHP version without any engine structure.
unit PhpExt.Embed.Collector;

{$I ../PhpExt.inc}

interface

/// Code that requires the script and writes its errors to a report file.
/// Both expressions are PHP strings; Prelude runs before the script.
function CollectorCode(const ReportExpression, ScriptExpression: RawByteString;
  const Prelude: RawByteString = ''): RawByteString;

implementation

const
  { Kinds are the ordinals of TPhpErrorKind.
    Fatal types are removed from error_reporting so PHP does not print them;
    error_get_last() still returns them. ini_set() may be disabled. }
  CollectorClass: RawByteString =
    'final class PhpDelphiErrors {'#10 +
    '  private const FATAL = E_ERROR | E_CORE_ERROR | E_COMPILE_ERROR | E_PARSE'#10 +
    '    | E_USER_ERROR | E_RECOVERABLE_ERROR;'#10 +
    '  private static string $report = '''';'#10 +
    '  private static string $script = '''';'#10 +
    '  private static ?string $reserve = null;'#10 +
    '  private static int $count = 0;'#10 +
    '  public static function install(string $report, string $script): bool {'#10 +
    '    foreach ([''file_put_contents'', ''base64_encode'', ''set_error_handler'','#10 +
    '        ''register_shutdown_function'', ''error_reporting'', ''error_get_last''] as $name) {'#10 +
    '      if (!function_exists($name)) { return false; }'#10 +
    '    }'#10 +
    '    if (@file_put_contents($report, "ready\n") === false) { return false; }'#10 +
    '    self::$report = $report;'#10 +
    '    self::$script = $script;'#10 +
    '    self::$reserve = str_repeat('' '', 65536);'#10 +
    '    error_reporting(error_reporting() & ~self::FATAL);'#10 +
    '    set_error_handler([self::class, ''onError'']);'#10 +
    '    register_shutdown_function([self::class, ''onShutdown'']);'#10 +
    '    return true;'#10 +
    '  }'#10 +
    '  public static function onError(int $no, string $message, string $file = '''', int $line = 0): bool {'#10 +
    '    if ($no === E_USER_ERROR || $no === E_RECOVERABLE_ERROR) { return false; }'#10 +
    '    if (!(error_reporting() & $no)) { return true; }'#10 +
    '    [$kind, $type] = match ($no) {'#10 +
    '      E_NOTICE => [1, ''E_NOTICE''], E_USER_NOTICE => [1, ''E_USER_NOTICE''],'#10 +
    '      E_DEPRECATED => [2, ''E_DEPRECATED''], E_USER_DEPRECATED => [2, ''E_USER_DEPRECATED''],'#10 +
    '      E_USER_WARNING => [0, ''E_USER_WARNING''], E_COMPILE_WARNING => [0, ''E_COMPILE_WARNING''],'#10 +
    '      default => [0, ''E_WARNING''],'#10 +
    '    };'#10 +
    '    self::add($kind, $type, $message, $file, $line);'#10 +
    '    return true;'#10 +
    '  }'#10 +
    '  public static function onThrowable(Throwable $error): void {'#10 +
    '    self::add($error instanceof ParseError ? 4 : 3, get_class($error),'#10 +
    '      $error->getMessage(), $error->getFile(), $error->getLine());'#10 +
    '  }'#10 +
    '  public static function onShutdown(): void {'#10 +
    '    self::$reserve = null;'#10 +
    '    $last = error_get_last();'#10 +
    '    if ($last === null || !($last[''type''] & self::FATAL)) { return; }'#10 +
    '    $type = match ($last[''type'']) {'#10 +
    '      E_PARSE => ''E_PARSE'', E_COMPILE_ERROR => ''E_COMPILE_ERROR'','#10 +
    '      E_CORE_ERROR => ''E_CORE_ERROR'', E_USER_ERROR => ''E_USER_ERROR'','#10 +
    '      E_RECOVERABLE_ERROR => ''E_RECOVERABLE_ERROR'', default => ''E_ERROR'','#10 +
    '    };'#10 +
    '    self::add($last[''type''] === E_PARSE ? 4 : 5, $type, $last[''message''],'#10 +
    '      $last[''file''], $last[''line'']);'#10 +
    '  }'#10 +
    '  private static function add(int $kind, string $type, string $message, string $file, int $line): void {'#10 +
    '    if (self::$count++ >= 200) { return; }'#10 +
    '    if (function_exists(''error_log'') && in_array(strtolower((string)ini_get(''log_errors'')),'#10 +
    '        [''1'', ''on'', ''yes'', ''true''], true)) {'#10 +
    '      @error_log(''PHP '' . $type . '': '' . $message . '' in '' . $file . '' on line '' . $line);'#10 +
    '    }'#10 +
    '    $message = str_replace(self::$script, ''script.php'', substr($message, 0, 8192));'#10 +
    '    if (basename($file) === basename(self::$script)) { $file = ''script.php''; }'#10 +
    '    @file_put_contents(self::$report, $kind . ''|'' . base64_encode($type) . ''|'''#10 +
    '      . base64_encode($message) . ''|'' . base64_encode($file) . ''|'' . $line . "\n", FILE_APPEND);'#10 +
    '  }'#10 +
    '}'#10;

function CollectorCode(const ReportExpression, ScriptExpression: RawByteString;
  const Prelude: RawByteString): RawByteString;
begin
  { require stays at global scope. Without a collector nothing is caught. }
  Result := CollectorClass +
    'if (PhpDelphiErrors::install(' + ReportExpression + ', ' + ScriptExpression + ')) {'#10 +
    '  try {'#10 + Prelude + 'require ' + ScriptExpression + '; }'#10 +
    '  catch (Throwable $phpDelphiError) { PhpDelphiErrors::onThrowable($phpDelphiError); }'#10 +
    '} else {'#10 + Prelude +
    '  require ' + ScriptExpression + ';'#10 +
    '}'#10;
end;

end.
