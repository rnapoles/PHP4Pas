# Changes

## Breaking
* `TPhpScript.Variables` is now `TPHPVariables` (was `TStrings`). Use
  `Variables.AddRawString('name=value')` or `AddVariable`.
* `TPhpScript.Execute` is now a function returning the output.

## Added
* `TPhpEngine`: `IniPath`, `Options`, `MaxInputTime`, `HTMLErrors`,
  `SearchLibraryPath`, `DLLFolder`, `ReportDLLError`, startup/shutdown events.
* `TPhpScript`: `Execute(file)`, `RunCode`, variables, constants, libraries,
  per-run settings, error and log events.
* `TPHPLibrary`, `tests/script` (`make test-script`).
* `Libraries` items reference a library through their `Target` property.
* Fixed the unit name in `sample/embed/demo1.dpr`.

## Verified
FPC on Linux x86_64 with PHP 8.3 NTS: unit, process, web, engine, thread, host,
script and CLI tests pass. Not compiled or run with Delphi, Lazarus (`lazbuild`),
Windows, thread safe PHP or other PHP versions.

## Legacy sources
The requested `lib\` files were not in the archive; the copies in
`docs/php4delphi` were used as the reference.
