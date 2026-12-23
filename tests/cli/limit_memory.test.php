<?php
// --memory stops a greedy script
declare(strict_types=1);
require __DIR__ . '/assert.php';

[$status, $output] = phprun('<?php echo strlen(str_repeat("a", 50000000));', '--memory=16');
same(1, $status);
same(true, str_contains($errors, 'memory size'));
same('', $output);
same(1, phprun('<?php ini_set("memory_limit", "-1");', '--memory=16')[0]);
