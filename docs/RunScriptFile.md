# RunScriptFile and BuildBootstrap

Unit: [`src/embed/PhpExt.Embed.Script.pas`](../src/embed/PhpExt.Embed.Script.pas)

PHP never receives the user script directly. A small temporary **bootstrap**
script is generated, and it `require`s the user file. `BuildBootstrap` writes
that script; `RunScriptFile` runs it and turns the outcome into a
`TPhpRunResult`.

```mermaid
flowchart TD
    A[RunScriptFile] --> B{Context given?}
    B -- yes --> C[CheckNames and ContextPrelude]
    B -- no --> D[BuildBootstrap]
    C --> D
    D --> E[Write private boot file]
    E --> F[Runtime runs the boot file]
    F --> G[Read error and value reports]
    G --> H[Delete temporary files]
```

## BuildBootstrap

```pascal
function BuildBootstrap(Variables: TStrings; const UserFile: string;
  const ReportFile: string = ''; const Prelude: RawByteString = ''): RawByteString;
```

It only builds text. It does not touch the disk or run PHP.

| Parameter | Meaning |
|---|---|
| `Variables` | `name=value` lines, or `nil`. Every value becomes a PHP string. |
| `UserFile` | Path of the script to `require`. |
| `ReportFile` | Where PHP writes its errors. Empty: errors are not collected. |
| `Prelude` | PHP code to run before the user script. It is inserted as is. |

The result is built in this order:

1. The `<?php` tag.
2. One assignment for each variable. Empty lines are skipped.
3. Without `ReportFile`: the prelude and the `require`.
4. With `ReportFile`: the collector from `PhpExt.Embed.Collector`, which holds
   the prelude and the `require`.

For `tool=Lazarus`, the user file `/tmp/app/main.php` and no report file:

```php
<?php
$tool = base64_decode('TGF6YXJ1cw==');
require base64_decode('L3RtcC9hcHAvbWFpbi5waHA=');
```

### Safety

* Values and paths are base64 encoded, so their content is never parsed as PHP.
* Names are written literally, so each one must pass `IsValidVariableName`: a
  PHP identifier that does not start with `_` and is not `this` or `GLOBALS`.
  A bad line raises `EPhpEmbed` with its line number.
* `Prelude` is **not** escaped. Never build it from untrusted input.

## RunScriptFile

```pascal
function RunScriptFile(const Runtime: IPhpRuntime; const UserFile: string;
  Variables: TStrings; const Prelude: RawByteString = '';
  Context: TPhpRunContext = nil; CollectErrors: Boolean = True): TPhpRunResult;
```

| Parameter | Meaning |
|---|---|
| `Runtime` | The process, in-process or threaded runtime. `nil` raises. |
| `UserFile` | An existing script. Its size and existence are not checked here. |
| `Variables` | Passed to `BuildBootstrap`. `TPhpScript` passes `nil`. |
| `Prelude` | Runs after the context code and before the script. |
| `Context` | Settings, constants and typed variables. The caller owns it. |
| `CollectErrors` | `False`: PHP prints its messages into the output. |

### Steps

1. **Prepare the context.** Names are validated, earlier results are cleared and
   the runtime is asked whether it implements `IPhpContextRuntime`.
2. **Create the files.** The boot file is always created. The error report is
   created when `CollectErrors` is true. The value file is created when PHP code
   has to return variables.
3. **Run.** `RunFileWith` for a context runtime, otherwise `RunFile`.
4. **Merge errors.** Errors from the script come first, then those from the
   runtime, such as a timeout. `Success` becomes false if any of them is an
   exception, parse error or fatal error.
5. **Read variables** into `Context.Results`.
6. **Clean up.** The temporary files are deleted, also after an exception.

### Who applies the context

| Context item | In process | In process, `RegisterGlobals = False` | Process backend |
|---|---|---|---|
| Settings | Zend functions | Zend functions | `-d` arguments |
| Constants | Zend functions | Zend functions | `define()` |
| Variables | Zend functions | `$_GET`, `$_REQUEST` | Assignments, in `$_GET` if `False` |
| Results | Symbol table | Value file | Value file |

A custom runtime without `IPhpContextRuntime` gets constants and variables as
PHP code, but `Settings` and `IniPath` are **ignored**.

The value file holds one `name|kind|base64` line per variable. The kinds are
1 null, 2 bool, 3 int, 4 float and 5 string. A shutdown function writes it, so
values are returned after `exit` too. It needs `register_shutdown_function`,
`file_put_contents` and `base64_encode`; if one is disabled, no values return.

### Errors

`Result.ErrorsCollected` is false when the collector could not start, for
example because a function it needs is disabled. The script still runs, and
`Result.Errors` then holds only what the runtime reported.

### Limits

* At most 200 errors are recorded, with messages cut at 8192 bytes.
* Only the first 4 MiB of each report file is read.
* Arrays and objects come back as the strings `Array` and `Object`.

## Examples

Plain variables:

```pascal
Lines := TStringList.Create;
try
  Lines.Add('name=World');
  Outcome := RunScriptFile(Runtime, 'C:\app\hello.php', Lines);
finally
  Lines.Free;
end;
```

Typed values with a context:

```pascal
Context := TPhpRunContext.Create;
try
  AddNamed(Context.Variables, 'quantity', TPhpValue.FromInt(3));
  Context.Want('total');   // the script sets $total
  Outcome := RunScriptFile(Runtime, FileName, nil, '', Context);
  // Context.Results now holds total, if the script defined it
finally
  Context.Free;
end;
```

`TPhpScript` does all of this for you. Use these functions directly only when
you work without the components.

## Related functions

* `RunScript` writes source text to a private file and calls `RunScriptFile`.
  It rejects code larger than `MaxScriptBytes` (8 MiB).
* `CheckScript` checks syntax only and uses neither function described here.
