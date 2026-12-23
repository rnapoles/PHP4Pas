<?php
/** Runs phprun on a temporary script and returns [exit code, stdout]. */
function phprun(string $code, string ...$variables): array
{
    [, $binary, $library] = $_SERVER['argv'];
    $script = tempnam(sys_get_temp_dir(), 'cli');
    file_put_contents($script, $code);
    $options = array_values(array_filter($variables, fn ($v) => str_starts_with($v, '--')));
    $variables = array_values(array_diff($variables, $options));
    $process = proc_open([$binary, ...$options, $library, $script, ...$variables],
        [1 => ['pipe', 'w'], 2 => ['pipe', 'w']], $pipes);
    $output = stream_get_contents($pipes[1]);
    $GLOBALS['errors'] = stream_get_contents($pipes[2]);
    $status = proc_close($process);
    unlink($script);
    return [$status, $output];
}

function same(mixed $expected, mixed $actual): void
{
    if ($expected !== $actual) {
        fwrite(STDERR, 'expected ' . var_export($expected, true) . ', got ' . var_export($actual, true) . "\n");
        exit(1);
    }
}
