<?php

// An extension that is not loaded is reported
declare(strict_types=1);

require __DIR__ . '/assert.php';

exec(escapeshellarg(PHP_BINARY) . ' -n ' . escapeshellarg(__DIR__ . '/../../tools/gen-stubs.php')
    . ' no_such_extension 2>&1', $output, $status);

same(1, $status);
same("Extension 'no_such_extension' is not loaded", implode('', $output));
