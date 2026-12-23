<?php
// Bad input gives exit code 2
declare(strict_types=1);
require __DIR__ . '/assert.php';

same(2, phprun('<?php echo 1;', 'bad name=1')[0]);
[, $binary] = $_SERVER['argv'];
exec(escapeshellarg($binary) . ' 2>/dev/null', $lines, $status);
same(2, $status);
