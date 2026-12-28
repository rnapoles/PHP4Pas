# Changes

## Compiler diagnostics
* Fixed unused units and variables, uninitialised-value hints, unreachable code
  and a method that hid `TObject.Dispatch`.
* The build files now hide the diagnostics that code cannot remove
  (`-vm4046,5024,5062,5071,6058`).

## Security review
* See `docs/SECURITY-REVIEW.md`: stale callables and object references are now
  refused, safer number conversion, `Secure` session cookies on HTTPS.

## Windows makefiles
* `Makefile.fpc`, `Makefile-mingw32.delphi` and `Makefile.delphi` have the
  `samples`, `stubs`, `test-stubs`, `test-script`, `library` and `test-all` targets.
* `make test` also runs the sample and stub tests.
* Fixed forward slashes in the FPC `pepatch.exe` commands of the `samples` target.

## PHP stub generator
* `tools/gen-stubs.php` writes editor and analyser stubs for a loaded extension
  (`docs/stub-generator.md`).
* `make stubs`, `make test-stubs`; `make test` includes the latter.

## ProduceInstance
* `TPHPClass.ProduceInstance` and `TPHPClassInstance.ToVariant` create PHP
  objects from Pascal. New value kind `pvObject`.
* Sample `samples/phpclass/support-tickets`.

## Native objects and arrays/callables in components
* `TPHPClass.NativeObject`; `TPHPClassInstance.AttachNative`, `Native`,
  `HasNative`, `ReleaseNative`.
* `TFunctionParam.AsArray`, `AsCallable`, `Call`; events return arrays with
  `ArrayToVariant` or a variant array.
* Array and callable parameters are now declared to PHP even without
  `StrictTypes`, so a wrong type raises instead of arriving as null.
* `StrictTypes` accepts `ptArray` as `ReturnType`.

## Opt-in strict types
* `StrictTypes`, `ReturnType` and `ReturnNullable` on component functions, class
  methods and interface methods; `Nullable` on parameters.
* Strict signatures raise `TypeError` / `ArgumentCountError`. Untyped ones are
  unchanged (`InvalidArgumentException`).
* `TPHPFunction` can now be assigned.

## Class model, constants and INI settings
* `TPHPClass`: static methods and properties, `Constants`, `ParentClass`,
  `BuiltInParent`, `ImplementsInterfaces`. New `TPHPInterface`.
* `TPHPExtension`: `Constants`, `IniEntries`, `IniValue`, `IniInteger`, `IniBoolean`.
* `core/`: static event methods (`AddStaticEventMethod`).
* `TPHPClassInstance` now descends from `TPHPPropertyValues`.

## Optional and default parameters in the components
* `TFunctionParam` has `Optional`, `DefaultValue`, `DefaultIsNull` and, during a
  call, `Supplied`. Used by `TPHPClass`, `TPHPExtension` and `TPHPLibrary`.

## Per-call parameters
* Breaking: `OnExecute` of `TPHPLibrary`, `TPHPExtension` and `TPHPClass` now
  receives a per-call copy of the parameters. The declared collection no longer
  holds argument values.
* Fixed: assigning a parameter or function parameter collection raised a
  conversion error because `TFunctionParam` had no `Assign`.

## TPHPExtension and TPHPClass
* New components port `phpModules.pas` and `phpClass.pas` on top of `core/` and
  `zend/`. See `docs/porting-extension-and-class.md` and `samples/`.
* `TPHPLibrary` now shares argument binding and parameter declaration with them
  (`ArgumentBinder`, `ParamSignature`).
* `make samples`, `make test-samples`; `make test` includes the latter.

## Breaking
* `TPhpScript.Variables` is now `TPHPVariables` (was `TStrings`). Use
  `Variables.AddRawString('name=value')` or `AddVariable`.
* `TPhpScript.Execute` is now a function returning the output.

## Added
* Host functions, `TPHPLibrary` and `PasObject` on PHP 8.0, 8.1 and 8.2
  (previously 8.3 and later). The in-process engine now also runs on PHP 8.0.
* `TPhpEngine`: `IniPath`, `Options`, `MaxInputTime`, `HTMLErrors`,
  `SearchLibraryPath`, `DLLFolder`, `ReportDLLError`, startup/shutdown events.
* `TPhpScript`: `Execute(file)`, `RunCode`, variables, constants, libraries,
  per-run settings, error and log events.
* `TPhpScript.ListVariables`; the demo lists the variables after each run.
* `TPhpScript.AddObjectInstance`, `TPhpEngine.ObjectBridge`. The package now
  requires the LCL.
* `make demo-app` and `make demo-objects` in the Delphi Makefiles build with
  `dcc64`.
* `make lazarus` and `make lazarus-objects` in `Makefile` and `Makefile.fpc`. The package and
  demo take extra compiler options from the `PHPEXT_OPTS` variable.
* `TPHPLibrary`, `tests/script` (`make test-script`).
* `Libraries` items reference a library through their `Target` property.
* Fixed the unit name in `sample/embed/demo1.dpr`.
* `sample/library`: `TPhpScript.AddLibrary` sample (`make library`), built and
  run on Linux only.

## Structure
* One class or interface per unit for the new code. `uses` clauses need the unit
  of each type named, for example `PhpExt.Components.PhpLibrary`,
  `PhpExt.Components.PhpFunction` and `PhpExt.Components.FunctionParams`.
* `zend/` is the single source for zval, string and reference layouts, type
  constants, executor offsets, function records and value marshalling.
* `PhpExt.Zend.Abi` now compiles without a `PHP8x` define, so that host packages
  can use it. `PhpModuleApi` is then undefined, so extensions still fail to build.

## Core types
* `ParamType` is now the core `TPhpType`; `tpString`, `tpInteger`, `tpFloat`,
  `tpBoolean` and `tpUnknown` remain as constants.
* Script values are carried as the core `TPhpValue` instead of a second set of
  scalar kinds.

## Verified
FPC on Linux x86_64 with PHP 8.3 NTS: unit, process, web, engine, thread, host,
script and CLI tests pass. `lazbuild` 3.0 on Linux builds `demo/phpdemo.lpi` and
the three sample projects. The package units (without the LCL registration unit)
also cross-compile for Win64 with FPC 3.2.2, not linked or run. Not tested with
Delphi, `lazbuild` on Windows, thread safe PHP or other PHP versions.

## Legacy sources
The requested `lib\` files were not in the archive; the copies in
`docs/php4delphi` were used as the reference.
