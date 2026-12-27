# PHP stub generator

A compiled extension is opaque to editors and static analysers. `tools/gen-stubs.php`
reads a loaded extension through reflection and writes declarations with empty
bodies, so `Invoice` or `pas_add()` are known to PhpStorm, Intelephense and PHPStan.

## Use

    php -d extension=./pas_invoice.so tools/gen-stubs.php pas_invoice pas_invoice.stub.php

The second argument is the extension name. Without an output file the stub goes to
standard output. PHP 8.0 or later; on Windows pass the `.dll` the same way.

    make stubs                                      # Linux, FPC
    mingw32-make -f Makefile.fpc stubs              # Windows, FPC
    mingw32-make -f Makefile-mingw32.delphi stubs   # Windows, Delphi
    make -f Makefile.delphi stubs                   # Windows, Delphi, Borland make

Each writes `pas_sample` and every sample into the `stubs` folder of its build
directory.

`samples/phpclass/invoice/pas_invoice.stub.php` is a committed example.

**Never include a stub at run time.** With the extension loaded it redeclares the
symbols; without it every call does nothing.

## Editor setup

* **PhpStorm:** Settings, PHP, Include Path: add the stub folder.
* **VS Code (Intelephense):** add the folder to `intelephense.environment.includePaths`.
* **PHPStan:** list the file under `scanFiles`.

## What is written

Constants, functions, classes and interfaces with their parents, public and
protected constants and properties, and methods, with types, references,
variadics and default values.

Not written: INI settings (PHP has no syntax to declare them), private members,
doc comments and attributes. A default that PHP cannot evaluate is written as
`null /* unknown default */`. The stub describes the PHP build it was generated
with, so regenerate it after changing the extension.

## Code

| File (`tools/stubgen/`) | Responsibility |
|---|---|
| `LiteralRenderer.php` | constant and default values |
| `TypeRenderer.php` | parameter, property and return types |
| `FunctionRenderer.php` | function and method signatures |
| `ClassRenderer.php` | classes and interfaces |
| `StubGenerator.php` | one file per extension, parents first |

## Tests

    make test-stubs

`tests/stubgen/` has one file per behaviour. `round_trip_test.php` loads the stub
of `pas_sample` without the extension and compares its API with the real one.
`invoice_snapshot_test.php` fails when the committed stub is out of date:
regenerate it with the first command above. Run `make test-stubs` after upgrading
PHP, as reflection output can change between releases.
