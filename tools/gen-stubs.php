<?php

// Usage: php -d extension=<library> tools/gen-stubs.php <extension> [output-file]

declare(strict_types=1);

require __DIR__ . '/stubgen/autoload.php';

function fail(string $message): void
{
    fwrite(STDERR, $message . "\n");
    exit(1);
}

if ($argc < 2 || $argc > 3) {
    fail('Usage: php -d extension=<library> gen-stubs.php <extension> [output-file]');
}
if (!extension_loaded($argv[1])) {
    fail("Extension '{$argv[1]}' is not loaded");
}

$stub = PhpExt\StubGen\StubGenerator::create()->generate(new ReflectionExtension($argv[1]));

if ($argc === 2) {
    echo $stub;
} elseif (file_put_contents($argv[2], $stub) !== strlen($stub)) {
    fail("Cannot write '{$argv[2]}'");
}
