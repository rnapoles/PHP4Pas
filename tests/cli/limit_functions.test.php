<?php
// --disable and --no-exec remove functions
declare(strict_types=1);
require __DIR__ . '/assert.php';

$code = '<?php echo (int) function_exists("phpversion"), (int) function_exists("exec");';
same([0, '11'], phprun($code));
same([0, '01'], phprun($code, '--disable=phpversion'));
same([0, '10'], phprun($code, '--no-exec'));
