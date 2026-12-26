# PHP4Pas: native PHP 8 extensions in Object Pascal

A rewrite of the extension framework of PHP4Delphi (original author: Serhiy
Perevoznyk) for PHP 8.0–8.6, in portable Object Pascal with no assembler.

## Layout

    src/core/          engine-independent domain (types, registry, safe math)
    src/zend/          PHP 8 ABI, symbol loading, marshalling, dispatch
    src/embed/         runtime contract, script helpers, process runtime
    src/engine/        in-process engines and zend_try
    src/components/    TPhpEngine and TPhpScript for VCL and LCL
    packages/          phpext_lcl.lpk (Lazarus), PhpExtVcl.dpk (Delphi)
    demo/              one demo window for LCL and VCL
    sample/            pas_sample extension, one unit per feature
    tests/unit/        one file per feature, no PHP required at run time
    tests/integration/ one PHP script per public behaviour
    tests/engine/      in-process engine tests, need the PHP library

## Build and test

| Platform             | Command                                        |
|----------------------|------------------------------------------------|
| Linux, FPC           | `make test`                                    |
| Windows, FPC         | `mingw32-make -f Makefile.fpc test PHP_DEF=PHP83` |
| Windows, Delphi 13   | `make -f Makefile.delphi -DPHP_DEF=PHP83 test` |
| Docker               | `docker compose run --rm --build test` (or `embed`) |
| In-process engines   | `make test-engine PHP_LIB=/usr/lib/libphp.so`   |
| Components and demo  | `make lazarus` (needs xvfb)                    |
| Lazarus extension    | `lazbuild sample/pas_sample.lpi` (PHP 8.3 NTS) |

`PHP_DEF` must match the PHP minor version (`PHP80`…`PHP86`). Thread-safe PHP
needs `PHPZTS` (automatic on Linux, `ZTS=1` / `-DZTS` on Windows).
Only 64-bit, non-debug PHP builds are supported.

## Verification status

Verified on Linux x86_64 with FPC 3.2.2, PHP built from the release tags:

| PHP | Mode | Suites |
|-----|------|--------|
| 8.0.30, 8.1.34, 8.2.37, 8.3.38, 8.6.1 | NTS | unit, integration, process, engine, thread, host, script |
| 8.0.30 | ZTS | the above and web |

The web suite needs the PHP session extension. The NTS builds were made without
it, so its two session tests failed there. The library sample and the object demo
were run on 8.0.30 and 8.2.37 NTS.

Not re-run for this change: PHP 8.4 and 8.5, ZTS 8.1 and later, Windows, Delphi,
the VCL package, IDE installation, Docker and the CI workflow.

## Web requests

`TPhpWebScript` answers requests of your own web server. It fills `$_GET`,
`$_POST`, `$_COOKIE`, `$_REQUEST` and `$_SERVER`, supports `session_start()`,
and returns the status, headers and body.

    Engine.Threaded := True;          // web servers call from several threads
    Engine.Active := True;
    Script.FileName := 'public/index.php';
    Script.Execute(Request, Response); // TPhpWebRequest, TPhpWebResponse

    make web && build/linux/web/webserver /usr/lib/libphp.so

- Use an in-process engine. With the process backend PHP discards `header()` and
  `setcookie()` (`Response.HeadersCaptured` is False).
- `multipart/form-data` and file uploads are not supported.
- `php://input` is empty; read `PhpDelphiRequest::body()`.
- A `Threaded` engine runs one script at a time.
- The script's output is buffered and returned when it ends.
- `FileName` must name a fixed script of yours, never a path taken from the URL.
- The sample server listens on all interfaces (FCL 3.2.2 cannot bind to one);
  firewall it.

## Testing every PHP version

    docker compose run --rm --build php86        # php80 ... php86, php86-zts

Each service uses the official `php` image of that release. `php80` ... `php85`
and `php86-zts` run ZTS builds, which ship `libphp.so`. `php86` runs the NTS
image, which does not, so it skips the in-process engine and host suites.
Locally, against any installed PHP:

    make test-all PHP=/opt/php/bin/php PHP_CONFIG=/opt/php/bin/php-config \
      PHP_LIB=/opt/php/lib/libphp.so

## Continuous integration

`.github/workflows/ci.yml` runs the Docker matrix above, the official
`php` images for 8.0–8.4 (NTS and ZTS), and Windows FPC for 8.0–8.6. The Delphi
job needs a self-hosted licensed runner with `PHP_DEF` set.

## Types and parameters

Declare each parameter and the return type:

    Registry.Add('pas_greet',
      [Param('name', ptString).WithDefault(TPhpValue.Null),
       Param('shout', ptBool).WithDefault(TPhpValue.FromBool(False))],
      ptString, PasGreet);

| Declaration | Effect |
|---|---|
| `ptBool`, `ptInt`, `ptFloat`, `ptString`, `ptArray`, `ptMixed` | parameter type |
| `.AsNullable` | accepts `null` |
| `.WithDefault(value)` | optional; arrays can only default to `[]` |
| `.AsByRef` | assign with `Args.SetRef` |
| `ptVoid`, `ptNone` | return type only; use `ptNone` for constructors |

Types are checked strictly, with or without `strict_types`: the only widening
is `int` to `float`. Arrays keep their order and keys (`IPhpArray`), and may be
nested up to 32 levels with 100 000 items in total. Objects and resources are
not supported.

## Constants and INI settings

See `sample/Sample.Configuration.pas`.

    Constants.Add('PAS_VERSION', TPhpValue.FromString('1.0.0'));
    Settings.Add('pas_sample.greeting', 'Hello', iaAnywhere); // ini_set allowed
    Settings.Add('pas_sample.max_name', '256', iaSystem);     // php.ini / -d only

Constants are `bool`, `int`, `float` or `string`. Setting names must start with
the module name. Functions read them through an injected `ISettingsReader`;
`TryParseQuantity` and `IniToBool` convert the text.

## Script limits

    Engine.TimeoutSeconds := 5;
    Engine.MemoryLimitMB := 64;
    Engine.OpenBaseDirs.Add('/srv/scripts');
    Engine.DisabledFunctions.Add('mail');
    Engine.BlockProcesses := True;   // exec, proc_open, FFI, ...
    Engine.Active := True;           // limits are fixed from here on

    phprun --timeout=5 --memory=64 --basedir=DIR --disable=mail --no-exec ...

**These limits are not a sandbox. Do not run hostile code.**

- A timeout or memory limit also disables `set_time_limit`, `ini_set` and
  `ini_alter`, so a script cannot raise it. `AllowScriptOverrides` keeps them.
- In process, PHP's timer counts CPU time on Linux: a script waiting in
  `sleep()` or on I/O is not stopped. The process backend also kills the child
  after `TimeoutSeconds` of wall clock time.
- `open_basedir` also includes a private temporary directory for the host's
  script copies. It does not apply to programs started by a script; use
  `BlockProcesses` as well.
- In-process limits are chosen when PHP starts. All engines in a process must
  use the same settings.

## Calling the application from scripts

Declare application functions and classes before the first engine starts:

    Extension := THostExtension.Create;                 // PhpExt.Embed.HostExtension
    Extension.Definition.Functions.AddEvent('app_title', [], ptString, MainForm.PhpTitle);
    Engine.HostModule := Extension;                     // or TPhpScriptEngine.Create(Lib, nil, Extension)
    Engine.Active := True;

- `AddEvent` and `AddEventMethod` take methods of your objects; the objects must
  outlive the engine. Classes, constants, settings and hooks work as in extensions.
- Needs PHP 8.0 to 8.6, and a host compiled with the matching `PHP_DEF`
  (and `PHPZTS`) with `src/zend` on the unit path. In process only.
- A callback cannot start another script.
- Test: `make test-host PHP_LIB=/usr/lib/libphp.so`.

## Hooks and phpinfo()

Set `Definition.Lifecycle` (derive from `TModuleLifecycle`) for module and request
startup and shutdown, and `Definition.Info` (`IModuleInfo`) for extra `phpinfo()`
rows. See `sample/Sample.Lifecycle.pas` and `Sample.Info.pas`. An extension
declares everything in a `TModuleDefinition` and returns `BindModule(Definition)`
from `get_module`.

## Source conventions

One class or interface per unit. Records, enumerations and plain functions may
share a unit.

## Adding a function

1. Create `sample/Sample.Name.pas` with a `TPhpFunction`.
2. Register it in `sample/Sample.Registration.pas`.
3. Add it to the `uses` clause of `pas_sample.dpr` (for Delphi).
4. Add a unit test (and list it in `run_unit_tests.dpr`) and an integration script.



## Selecting the PHP version

Pass `-dPHP8x` (the Makefiles do this) or enable one line at the top of
`src/PhpExt.inc`. The include file derives `PHP800` to `PHP860` ("or later") and
`PHPHOSTFUNCTIONS` (any selected version) from it.

## Script settings, variables and libraries

    Engine := TPhpEngine.Create(Self);
    Engine.SearchLibraryPath := True;          // PHP_LIB_PATH, then PATH
    Engine.IniPath := '/etc/php/php.ini';      // file or folder
    Engine.Options.MemoryLimit := '256M';      // overrides php.ini
    Script := TPhpScript.Create(Self);
    Script.Engine := Engine;
    Script.AddLibrary(PHPLibrary1);            // before the engine is active
    Engine.Active := True;

    Script.AddVariable('x', 2);
    Script.AddConstant('PI', 3.14);
    Script.RunCode('$z = $x * PI;');
    Caption := Script.VariableByName('z').Value;

* `TPhpEngine.Options` apply when PHP starts; `TPhpScript.Options` apply to each
  run (engine functions in process, `-d` with the process backend). `Custom`
  takes any other `name=value` line. Engine limits (`MemoryLimitMB`,
  `TimeoutSeconds`) win over engine options.
* In process, constants and variables are registered with Zend functions. The
  process backend and `RegisterGlobals = False` generate PHP code instead.
* Variables the script creates are read back when their `$name` appears in the
  code or file being run. Arrays and objects read as `Array` and `Object`.
* `TPHPLibrary` needs the in-process engine, PHP 8.0 to 8.6 and the matching
  `PHP8x` define. PHP starts once per process, so add all libraries first.
  With a threaded engine `OnExecute` runs on the PHP thread.
* `OnLogMessage` is raised by the in-process engines only, for messages that PHP
  sends to the SAPI log (`ErrorLog` empty).
* `php.ini` is chosen when PHP starts. A script `IniPath` starts an inactive
  engine; with the process backend it applies to each run.

## Objects in scripts

    uses PhpExt.Components.ControlMethods;     // Click, Show, Hide, SetFocus

    Engine.ObjectBridge := True;               // if added after activation
    Script.AddObjectInstance(Button1);         // $Button1, from Button1.Name
    Script.AddObjectInstance(Button2, 'btn2');
    Script.RunCode('$Button1->Click(); $btn2->Caption = "Ok";');

* Scripts use PHP syntax (`$object->member`). Variable names are case
  sensitive; member names are not.
* Published properties can be read and assigned, including those of nested
  objects (`$btn2->Font->Size`). An object cannot be assigned to a property.
* Methods must be registered with `RegisterPhpMethod`
  (`PhpExt.Components.ObjectMethods`).
* Needs PHP 8.0 to 8.6, the in-process engine and `-dPHP80` ... `-dPHP86`,
  plus `-dPHPZTS` for a thread safe PHP, in the custom options of **both** the
  `phpext_lcl` package and the project.
  `make lazarus-objects` does this for the demo through `PHPEXT_OPTS`, with
  `Makefile` or `Makefile.fpc`; with Delphi use `demo-objects`.
* Access runs on the main thread. A script cannot be started from code that a
  script is calling. Instances that are not components must outlive the script.

## Library sample

`sample/library/` publishes two Pascal events as PHP functions with
`TPhpScript.AddLibrary`. It needs PHP 8.0 or later.

    make library
    build/linux/library/librarydemo /usr/lib/libphp.so
    build/linux/library/librarydemo /usr/lib/libphp.so sample/library/scripts/library.php

Windows (thread safe PHP also needs `ZTS=1`, as for the other targets):

    mingw32-make -f Makefile.fpc library
    build\win64-fpc\librarydemo.exe C:\php\php8ts.dll

## Command line sample

`sample/cli/` runs a script with `TPhpScript`, with no GUI library.

Windows, with any official PHP build:

    mingw32-make -f Makefile.fpc cli
    build\win64-fpc\phprun.exe C:\php\php.exe sample\cli\scripts\hello.php name=Ana

Linux:

    make cli
    build/linux/cli/phprun /usr/bin/php sample/cli/scripts/hello.php name=Ana

Exit codes: 0 success, 1 script failure, 2 usage or host error.

## Running scripts

Every backend implements `IPhpRuntime` (`RunFile`, `CheckSyntax`).

| Class (own unit) | Uses | `Method` |
|---|---|---|
| `TPhpScriptEngine` | `php_execute_*`, in process | `smExecuteScript`, `smExecuteScriptEx` (PHP 8.4), `smExecuteSimpleScript` |
| `TPhpEvalEngine` | `zend_eval_*`, in process | `evString`, `evStringEx`, `evStringL`, `evStringLEx` |
| `TPhpProcessRuntime` | starts `php` / `php.exe` | |

    Runtime := TPhpScriptEngine.Create('C:\php\php8ts.dll');
    Result := Runtime.RunFile('script.php');     // Result.Success, Result.Output
    Result := Runtime.CheckSyntax('script.php'); // php_lint_script

The in-process engines use no `php_embed` function. `PhpExt.Engine.Host`
registers a minimal SAPI itself, so they load the ordinary `php8ts.dll`,
`php8.dll` or `libphp.so`.

- PHP 8.0 to 8.6, 64-bit. One PHP instance per process, used from one thread.
  Both engine classes share it; it cannot be restarted after release.
- Each run is a new request. A fatal error does not stop the host, but a crash
  inside PHP or an extension does. The process backend isolates that.
- Scripts have the rights of the host process. This is not a sandbox.
- `zend_eval_string` and `zend_eval_string_ex` reject NUL bytes in source.

### zend_try

`PhpExt.Engine.Bailout` provides `zend_try`, `zend_first_try`, `zend_catch`,
`zend_end_try` and `zend_bailout` on the C runtime's `setjmp`:

    var Frame: TZendFrame;
    if not zend_first_try(Frame, Body, @Data) then
      { zend_catch(Frame) is True here };
    zend_end_try(Frame);

`Body` is a procedure, because the frame that called `setjmp` must stay alive.
It may only call C code: `longjmp` skips Pascal cleanup, so no exceptions,
`try` blocks or managed types inside it. `zend_try` restores the previous
target before it returns. The unit is compiled without optimisation.

On Windows it calls `__intrinsic_setjmp` from `vcruntime140.dll` with a null
frame, so `longjmp` restores registers without SEH unwinding.

`TPhpEngine.Backend`: `pbAuto` picks `TPhpScriptEngine` for a `.dll`/`.so` and
the process runtime otherwise; `pbScript`, `pbEval` and `pbProcess` force one.
All backends take `IniSettings`; the process runtime also stops a script after
`TimeoutMs`.

    phprun [--eval] [--lint] <php.exe | PHP library> script.php [name=value ...]

## Classes and interfaces

Declare them in a `TClassRegistry`, parents and interfaces first. One PHP class
per unit: see `sample/Sample.ShapeInterface.pas`, `Sample.Rectangle.pas` and
`Sample.Square.pas`.

| Call | Declares |
|---|---|
| `Add`, `AddInterface` | a class or an interface |
| `Extends`, `ExtendsBuiltIn` | a Pascal parent, or `Exception` and some SPL exceptions |
| `AddInterface` (on a definition) | implements, or extends for interfaces |
| `AddConstant` | public constant: `null`, `bool`, `int`, `float`, `string` |
| `AddProperty`, `AddTypedProperty` | public, protected or private; instance or static |
| `AddMethod`, `AddStaticMethod`, `AddAbstractMethod` | methods |

- `AddProperty` is private by default; `AddTypedProperty` is public by default.
- Typed properties are `mixed`, `bool`, `int`, `float`, `string` or `array`,
  optionally nullable. An array property can only default to `null`.
- Instance methods receive `IPhpObject`; static methods receive `IPhpProperties`
  for the static properties of the declaring class.
- `ValidateClasses` rejects declarations PHP would refuse at startup. It is
  stricter than PHP: overrides and implementations need identical types.
- Not supported: abstract or final classes, readonly properties, enums, traits,
  PHP's built-in interfaces, and returning objects from Pascal.

## Exceptions

    Classes.Add('PasShapeException').ExtendsBuiltIn(bpRuntimeException);
    ...
    raise EPhpThrow.Create('PasShapeException', 'Bad shape', 1);

PHP code catches it by class. An unknown or non-throwable name falls back to
`Exception`. `EPhpArgument` (bad arguments, overflow) is thrown as
`InvalidArgumentException`; other framework errors remain `Exception`.

## Components

Lazarus: open `packages/phpext_lcl.lpk`, then Compile and Install.
Delphi: open `packages/PhpExtVcl.dpk`, then Build and Install.
Both add `TPhpEngine` and `TPhpScript` to the **PHP** palette page. The IDE
never starts PHP at design time.

## Background execution

    Engine.Threaded := True;            // before Active
    Engine.Active := True;
    Script.OnExecuted := ScriptDone;    // fires on the main thread
    Script.ExecuteAsync;                // returns at once

- All threaded engines share one dedicated PHP thread; their scripts run one
  after another. `Execute` and `CheckSyntax` also run there, and block.
- `Script.Running` is True until just before `OnExecuted`. A failure to run the
  script is reported in `Errors`.
- There is no cancel. Deactivating or freeing an engine waits for its running
  script, so set `TimeoutSeconds` or `TimeoutMs`.
- Host functions run on the PHP thread: use `TThread.Synchronize` or `Queue` for
  any UI access, and do not call PHP from the synchronized code.
- Do not mix threaded and non-threaded in-process engines: PHP stays on the
  thread that started it.
- Manage engines and scripts from the main thread. On Unix, `cthreads` must be
  the first unit of the program. Console programs call `CheckSynchronize`.
- `make test-thread` runs the tests against `libphp`.

## Native objects

Call `EnableNative` on a class, then `Self.AttachNative(Instance)` in its
constructor and `Self.Native` in its methods. The instance is held by a PHP
resource, so it is freed when the last PHP object using it dies, when
`ReleaseNative` is called, or at request shutdown.

- `clone` shares the instance; it is freed with the last copy.
- A serialized or forged object raises "closed".
- A destructor must not call back into PHP.
- Call `Self.CheckFileAccess` before opening a path. It requires an absolute
  local path and applies `open_basedir`.

Samples: `PasFile` and `PasSocket`. A database handle follows the same pattern
(no database sample is included). `PasSocket` can reach any host the server can,
so do not pass it untrusted addresses.

## Callables

Declare a parameter as `ptCallable`, read it with `Args.AsCallable` and invoke it
with `Call`. A PHP exception, `exit` or fatal error raises
`EPhpCallbackAborted`; let it propagate. Callbacks nest up to 64 levels and take
up to 8 arguments. A callable is valid only during the current request: to keep
an event handler, use `Self.SetCallable` and `GetCallable`, never a Pascal field.

Samples: `pas_map`, `PasFile::eachLine` and `PasEvents`.

## Safety rules

- Range and overflow checks are on; sizes and integer sums are checked.
- Each value is limited to 16 MiB of string data, 100 000 array items and 32 levels.
- Argument and return types are strict; Pascal exceptions never reach the engine.
- No variadic (format string) engine functions are called.
- The project contains no C code, so C hardening flags do not apply.

## Not ported

PHP4Applications, the web request components (GET/POST/session emulation),
The project wizard.
See `docs/AUDIT.md`.

## Windows extension builds

PHP on Windows refuses a DLL whose PE linker version differs from its own
("linked with 8.0, but the core is linked with 14.44"). All three Windows
makefiles run `tools/pepatch.dpr` after the build to copy the version from
`php8ts.dll` or `php8.dll`.

    mingw32-make -f Makefile-mingw32.delphi test    (detects PHP_DEF and ZTS)
    mingw32-make -f Makefile.fpc test               (detects PHP_DEF and ZTS)
    make -f Makefile.delphi -DPHP_DEF=PHP84 -DZTS -DPHP_LIB=C:\php\php8ts.dll test

## Script errors

`TPhpScript.Errors` (and `TPhpRunResult.Errors`) lists what went wrong, apart
from `Output`:

    Script.Execute;
    for Error in Script.Errors do      // PhpExt.Embed.Errors
      Log(Error.Kind, Error.TypeName, Error.Message, Error.FileName, Error.Line);

- Kinds: warning, notice, deprecation, exception, parse, fatal. The last three
  make `Succeeded` False. The script you supplied is reported as `script.php`.
- `@` and `error_reporting` are respected. At most 200 errors are kept.
- `phprun` writes errors to stderr.
- A script that installs its own error handler takes those errors over.
- If `DisabledFunctions` removes a function the collector needs, or memory is
  too low to start it, `ErrorsCollected` is False and messages stay in `Output`.
- The report passes through a private temporary file that the script itself
  could modify. Do not treat it as trustworthy for untrusted code.

## Strict types in components

Set `StrictTypes` on a `TPHPFunction`, `TPHPClassMethod` or
`TPHPInterfaceMethod` to declare each parameter's `ParamType` and the
`ReturnType` to PHP (visible through reflection).

    Method.StrictTypes := True;
    Method.ReturnType := ptInt;       // ptMixed, ptBool, ptInt, ptFloat, ptString, ptVoid
    Param.ParamType := ptInt;
    Param.Nullable := True;           // ?int

* No conversion takes place, as with `declare(strict_types=1)`, even when the
  calling script is not strict. An int is accepted where a float is declared.
* A wrong argument or return value raises `TypeError`; a missing argument raises
  `ArgumentCountError`.
* Array and callable types are rejected, because events cannot receive them.
* A method and the interface or parent method it implements must use the same
  types, so set `StrictTypes` on both.
