<?php
// Usage: php run.php <path-to-extension>
$extension = realpath($argv[1] ?? '') ?: exit("extension not found\n");
$failed = 0;
foreach (glob(__DIR__ . '/*.phpt.php') as $file) {
    $command = sprintf('%s -n -d extension=%s %s', escapeshellarg(PHP_BINARY),
        escapeshellarg($extension), escapeshellarg($file));
    passthru($command, $status);
    echo ($status === 0 ? 'PASS ' : "FAIL($status) "), basename($file, '.phpt.php'), "\n";
    $failed += $status === 0 ? 0 : 1;
}
exit($failed === 0 ? 0 : 1);
