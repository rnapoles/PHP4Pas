<?php

// The stub of pas_sample declares the same API as the extension
declare(strict_types=1);

require __DIR__ . '/assert.php';

// $argv[1]: path of pas_sample
$php = escapeshellarg(PHP_BINARY) . ' -n';
$load = ' -d extension=' . escapeshellarg($argv[1]);
$describe = escapeshellarg(__DIR__ . '/describe.php');
$stub = tempnam(sys_get_temp_dir(), 'stub');

exec($php . $load . ' ' . escapeshellarg(__DIR__ . '/../../tools/gen-stubs.php')
    . ' pas_sample ' . escapeshellarg($stub), $output, $status);
same(0, $status);

$fromExtension = shell_exec($php . $load . ' ' . $describe);
$fromStub = shell_exec($php . ' ' . $describe . ' ' . escapeshellarg($stub));
unlink($stub);

same(true, str_contains((string) $fromExtension, 'pas_add'));
same($fromExtension, $fromStub);
