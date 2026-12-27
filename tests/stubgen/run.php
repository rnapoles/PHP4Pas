<?php

// Usage: php run.php <pas_sample library> <pas_invoice library>
declare(strict_types=1);

$libraries = array_map('realpath', array_slice($argv, 1));
if (count(array_filter($libraries)) !== 2) {
    fwrite(STDERR, "two extension libraries are required\n");
    exit(1);
}

$failed = 0;
foreach (glob(__DIR__ . '/*_test.php') as $test) {
    $command = implode(' ', array_map('escapeshellarg', array_merge([PHP_BINARY, '-n', $test], $libraries)));
    passthru($command, $status);
    echo $status === 0 ? 'PASS ' : "FAIL($status) ", basename($test, '.php'), "\n";
    $failed += $status === 0 ? 0 : 1;
}
exit($failed === 0 ? 0 : 1);
