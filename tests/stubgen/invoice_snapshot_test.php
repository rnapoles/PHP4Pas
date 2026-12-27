<?php

// The committed invoice stub is up to date
declare(strict_types=1);

require __DIR__ . '/assert.php';

// $argv[2]: path of pas_invoice
$actual = shell_exec(escapeshellarg(PHP_BINARY) . ' -n -d extension=' . escapeshellarg($argv[2])
    . ' ' . escapeshellarg(__DIR__ . '/../../tools/gen-stubs.php') . ' pas_invoice');

$expected = file_get_contents(__DIR__ . '/../../samples/phpclass/invoice/pas_invoice.stub.php');
same(str_replace("\r\n", "\n", $expected), str_replace("\r\n", "\n", (string) $actual));
