# How script variables are captured

`TPhpScript` sends variables and constants to PHP before a run and reads the
variables back afterwards. How it does this depends on the `IPhpRuntime`
implementation: in process it uses Zend Engine functions, while the process
backend uses generated PHP code and a temporary file.

## By runtime

| `IPhpRuntime` implementation | Setting variables | Reading them back |
|---|---|---|
| `TPhpScriptEngine` (via `TPhpEngineBase`) | Zend functions | Zend functions |
| `TPhpEvalEngine` (via `TPhpEngineBase`) | Zend functions | Zend functions |
| `TPhpThreadRuntime` | Forwards to the wrapped engine | Forwards to the wrapped engine |
| `TPhpProcessRuntime` | Generated PHP code | Temporary file |
| Test fakes (`TFakeRuntime`, `TSlowRuntime`) | Generated PHP code, never executed | Nothing is captured |

A runtime takes part through `IPhpContextRuntime`. `NativeValues` says whether
it uses Zend functions, and `RunFileWith` receives a `TPhpRunContext` holding
the settings, constants, variables and wanted names. `RunScriptFile` chooses the
path from that answer.

## In process

Unit: `src/engine/PhpExt.Engine.Values.pas`

1. `ApplyContext` runs before the script. It writes each value into PHP's global
   symbol table with `zend_hash_str_update`, and registers constants with the
   `zend_register_*_constant` functions.
2. The script runs.
3. `ReadContext` runs before the request ends. It looks up each wanted name with
   `zend_hash_str_find` and converts the zval to a `TPhpValue`.

## Process backend

Unit: `src/embed/PhpExt.Embed.ContextScript.pas`

The Pascal process can't reach the child's memory, so `ContextPrelude` generates
PHP that:

1. Defines the constants and assigns the variables, with values base64 encoded.
2. Registers a shutdown function that writes each wanted variable as
   `name|type|base64` to a temporary file.

`ReadValues` then parses that file.

## Temporary files in process

Temporary files are still used in process, but not to carry variable values:

- The source, when you run `Code` or `RunCode`.
- A bootstrap script.
- The error report, when `HandleErrors` is on.

The exception is `RegisterGlobals = False`. Constants still use Zend functions,
but variables go into `$_GET` and `$_REQUEST` through generated PHP and come back
through the temporary file.

## Which variables are captured

Neither path enumerates the symbol table. Only these names are requested:

- Variables declared in `Variables`.
- Every `$name` found in the code or file being run (`WantVariables`). Scanned
  names stop being added once the list reaches 1,000.

A declared variable keeps its `Variables` item, which receives the new value.
Other captured variables are available through `VariableByName` and
`ListVariables` until the next run.

## Limits

- A variable created only by an included file, `extract()` or `$$name` is missed
  unless you declare it or its `$name` appears in the scanned code.
- Arrays and objects come back as the text `Array` or `Object`.
- The process backend captures nothing if the child is killed (for example on
  timeout) or the required functions are disabled.
- Changes made by your own shutdown functions or destructors may not be
  captured.
