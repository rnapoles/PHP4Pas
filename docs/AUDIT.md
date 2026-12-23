# Audit of the legacy code

The legacy `lib/` units were replaced, not patched: they target PHP 4/5 APIs
(TSRMLS, the old zval layout) that no longer exist.

| Legacy location | Problem | Resolution |
|---|---|---|
| `DelphiFunctions.pas`, `phpClass.pas` property wrappers | hand-written x86 stack frames | replaced by `PhpExt.Zend.Classes` and `Objects` |
| `zendapi.pas` `zend_get_parameters` | asm push loop, register convention | arguments read from the call frame in Pascal |
| `zendapi.pas`, `phpapi.pas` globals access | asm TSRM lookups, pointers cast to `integer` | not needed; 64-bit safe types |
| `zendapi.pas` `object_init` | asm stack manipulation | not ported |
| `php4delphi.pas` error callback | asm write to an engine pointer | errors are captured with the script output |
| `zend_dynamic_array.pas` | `size * element_size` can overflow; capacity 0 never grows; realloc unchecked; `pop` underflows | `TSafeArray<T>` |
| `phpapi.pas` `GetTrackHash` | `new(data)` is never freed | not ported |
| `phpapi.pas` `zval2variant` | strings truncated at the first NUL byte | length-based copies |
| `zendapi.pas` `GetGlobalResource` | swallows all exceptions and returns `nil` | explicit symbol validation at load |
