<?php
// Usage: php run.php <phprun binary> <php embed library>
if ($argc !== 3) {
    exit("usage: run.php <phprun> <library>\n");
}
$failed = 0;
foreach (glob(__DIR__ . '/*.test.php') as $file) {
    $command = implode(' ', array_map('escapeshellarg', [PHP_BINARY, $file, $argv[1], $argv[2]]));
    passthru($command, $status);
    echo ($status === 0 ? 'PASS ' : "FAIL($status) "), basename($file, '.test.php'), "\n";
    $failed += $status === 0 ? 0 : 1;
}
exit($failed === 0 ? 0 : 1);
