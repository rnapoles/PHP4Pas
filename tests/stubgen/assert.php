<?php

declare(strict_types=1);

require __DIR__ . '/../../tools/stubgen/autoload.php';

function same(mixed $expected, mixed $actual): void
{
    if ($expected !== $actual) {
        fwrite(STDERR, 'expected ' . var_export($expected, true) . ', got ' . var_export($actual, true) . "\n");
        exit(1);
    }
}
