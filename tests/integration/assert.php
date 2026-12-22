<?php
function same(mixed $expected, mixed $actual): void
{
    if ($expected !== $actual) {
        fwrite(STDERR, 'expected ' . var_export($expected, true) . ', got ' . var_export($actual, true) . "\n");
        exit(1);
    }
}

function throwsMessage(string $needle, callable $call): void
{
    try {
        $call();
    } catch (Exception $e) {
        same(true, str_contains($e->getMessage(), $needle));
        return;
    }
    fwrite(STDERR, "expected an exception containing '$needle'\n");
    exit(1);
}
