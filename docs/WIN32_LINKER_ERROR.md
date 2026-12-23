# Windows: "linked with X.Y, but the core is linked with 14.Z"

## Symptom

The extension builds, but PHP refuses to load it:

    Warning: PHP Startup: Can't load module '...\build\win64-delphi\php_pas_sample.dll'
    as it's linked with 8.0, but the core is linked with 14.44 in Unknown on line 0

    Fatal error: Uncaught Error: Call to undefined function pas_sum()

With FPC the message says `linked with 3.22`. The fatal error is only a
consequence: the module never loaded, so none of its functions exist.

The unit tests still pass because they never load the DLL into PHP.

## Cause

Every Windows executable records, in its PE header, the version of the linker
that produced it (`MajorLinkerVersion`, `MinorLinkerVersion`).

Official PHP 8 builds are produced with Microsoft Visual C++ (linker 14.x).
Before loading a module, PHP compares the two versions
(`is_compatible` in `win32/winutil.c` of php-src):

- the major version must be the same (14);
- the module's minor version, compared in tens (`minor / 10`), must not be
  newer than PHP's. With a 14.44 core, 14.0 to 14.49 are accepted.

The check protects against mixing incompatible Microsoft C runtimes. Delphi
and Free Pascal use their own linkers and version numbers, so they fail it
although this extension does not depend on the Visual C++ runtime: memory
handed to PHP is allocated with PHP's `_emalloc`.

| Binary                | Linker version |
|-----------------------|----------------|
| PHP 8.4.27 (observed) | 14.44          |
| Delphi 13 (observed)  | 8.0            |
| FPC (observed)        | 3.22           |

## Solution

`tools/pepatch.dpr` copies the two version bytes from the PHP DLL into the
extension after linking:

    pepatch.exe <extension.dll> <php8ts.dll | php8.dll>

The bytes are at `e_lfanew + 26` and `e_lfanew + 27`, where `e_lfanew` is the
32-bit value at file offset `0x3C`. No code or data is changed.

All Windows makefiles run it automatically:

    mingw32-make -f Makefile-mingw32.delphi test
    mingw32-make -f Makefile.fpc test
    make -f Makefile.delphi -DPHP_DEF=PHP84 -DZTS -DPHP_LIB=C:\php\8.4.27\php8ts.dll test

Use the DLL of the PHP installation that will load the extension. After
upgrading PHP, rebuild.

## Check a DLL

In PowerShell, with the full path of the DLL:

    $b = [IO.File]::ReadAllBytes('C:\php\8.4.27\php8ts.dll')
    $o = [BitConverter]::ToInt32($b, 0x3C)
    '{0}.{1}' -f $b[$o + 26], $b[$o + 27]

## Side effects

- Patching invalidates an Authenticode signature. Sign the DLL after patching.
- The PE checksum is not recalculated. Ordinary user-mode DLLs load without it.
- The patch only satisfies this check. It does not make an incompatible build
  compatible.

## The next checks PHP makes

The extension must also match PHP's module API and thread safety.

| PHP setting        | Build setting                                      |
|--------------------|----------------------------------------------------|
| 8.4                | `PHP_DEF=PHP84`                                    |
| Thread safe (TS)   | `ZTS=1` (mingw32-make) or `-DZTS` (Borland make)   |
| Non thread safe    | `ZTS=0`, or omit `-DZTS`                           |

`Makefile.fpc` and `Makefile-mingw32.delphi` detect both from the `php` on
`PATH`. `Makefile.delphi` needs them on the command line. To see the values:

    php -i | findstr /C:"PHP Extension Build" /C:"Thread Safety"

## Verification status

`pepatch` passed `tests/tools/test_pepatch.php` on Linux with synthetic PE
headers. Loading a patched DLL into PHP on Windows has not been verified yet.
