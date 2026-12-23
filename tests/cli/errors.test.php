<?php
// Script errors go to stderr with type, file and line; stdout stays clean
declare(strict_types=1);
require __DIR__ . '/assert.php';

[$status, $output] = phprun("<?php\necho 'a';\necho \$missing;\necho 'b';");
same([0, 'ab'], [$status, $output]);
same(true, str_contains($errors, 'E_WARNING: Undefined variable $missing in script.php on line 3'));

[$status, $output] = phprun("<?php\necho 'x';\nthrow new RuntimeException('boom');");
same([1, 'x'], [$status, $output]);
same(true, str_contains($errors, 'RuntimeException: boom in script.php on line 3'));

[$status, $output] = phprun("<?php\nmissing();");
same([1, ''], [$status, $output]);
same(true, str_contains($errors, 'Error: Call to undefined function missing() in script.php on line 2'));

[$status, $output] = phprun("<?php\necho (;");
same([1, ''], [$status, $output]);
same(true, str_contains($errors, 'ParseError: '));

[$status, $output] = phprun("<?php\nfunction f() {}\nfunction f() {}");
same([1, ''], [$status, $output]);
same(true, str_contains($errors, 'E_COMPILE_ERROR: '));

[$status, $output] = phprun("<?php\ntrigger_error('stop', E_USER_ERROR);");
same([1, ''], [$status, $output]);
same(true, str_contains($errors, 'stop'));

same([0, ''], phprun('<?php echo @$missing;'));
same('', $errors);

[$status, $output] = phprun("<?php\necho (;", '--lint');
same([1, ''], [$status, $output]);
same(true, str_contains($errors, 'E_PARSE: syntax error'));
