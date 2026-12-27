# Security review

## Scope
Read: the `zend/` marshalling, dispatch, object, callable and lifecycle code;
the main `engine/` units; temporary files, process launcher and script runner in
`embed/`; `web/`; and the component units that convert values or expose objects.
Not read line by line: the other component and core units, error parsing, demos,
makefiles, Docker files and CI. This is not an independent audit.

## Fixed

| # | Severity | Problem | Fix | Evidence |
|---|----------|---------|-----|----------|
| 1 | High | A PHP callable kept by Pascal past its request was called and released after PHP freed it | Each captured value records its request and is refused afterwards | Reproduced with valgrind (invalid reads); test `HostCallableTests` |
| 2 | High | Same pattern for `IPhpObject` and produced object references | Same request check | Code reading; no test |
| 3 | Medium | A returned object without a live engine value failed outside the exception handlers, inside the PHP C stack | Validated before writing | Code reading; no test |
| 4 | Medium | A float outside the integer range became `Low(Int64)` silently for component `int` parameters | Raises an argument error | `VariantValueSafetyTests` |
| 5 | Medium | Component number conversion depended on the OS decimal separator | Invariant format | `VariantValueSafetyTests` |
| 6 | Medium | The session cookie lacked `Secure` on HTTPS requests unless configured | Set automatically when `Request.Https` | Code reading; no test |
| 7 | Low | A line break in a process engine setting could add further `-d` settings | Multi-line arguments are refused | Code reading; no test |
| 8 | Low | Each per-run INI setting kept a name string until the request ended | Released | Code reading; no test |
| 9 | Low | A failed write left a partial temporary script | Deleted | Code reading; no test |
| 10 | Low | `request-metrics` sample counters raced on thread safe PHP | Atomic updates | Code reading; no test |

## Open risks (not changed)

| Severity | Risk | Recommendation |
|----------|------|----------------|
| Medium | `pas_object_*` handles are sequential integers, so a script can reach every object exposed to PHP in the process | Expose objects to trusted scripts only, or add per-run random handles |
| Medium | Embedded scripts have the rights of the host process | Never run untrusted code; limits are not a sandbox |
| Low | Core `IPhpObject.Native` returns any object stored by the extension; Reflection can move it between classes | Check with `is`; `TPHPClassInstance.Native(AClass)` already does |
| Low | Without `StrictTypes`, non-numeric text becomes 0 | Enable `StrictTypes` for untrusted input |
| Low | Pascal array keys use an unseeded hash (collision cost not measured) | Limit untrusted array sizes |
| Low | `TPhpThreadRuntime.Close` can race a call from another thread | Stop callers before closing |
| Low | Behind a TLS proxy `Request.Https` is false | Set `CookieSecure` |

## Verification
Linux x86_64, FPC 3.2.2.

* System PHP 8.3 NTS: `make test-all` passes.
* Valgrind, `pas_sample` with 200 rounds of calls: no errors, no lost memory.
* Valgrind, host tests: no invalid reads or writes. Remaining reports are
  uninitialised-value warnings in `zend_string_equal_val` and one 384 byte
  object allocated inside PHP.
* FPC heaptrc, unit tests before the fixes: no unfreed blocks.
* PHP 8.0.30-zts: `make test-all` passes. PHP 8.0.30 to 8.6.1 (NTS) and 8.6.1
  ZTS built from source: all suites pass except two web session tests, which
  fail there with and without these changes (checked on 8.3.38) because the
  builds lack the session extension.

Not tested: Windows, Delphi, VCL, IDE installation, Docker.
