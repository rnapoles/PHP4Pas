<?php
declare(strict_types=1);

function expect(bool $ok, string $what): void
{
    if (!$ok) {
        fwrite(STDERR, "FAIL $what\n");
        exit(1);
    }
}

expect(metrics_requests() === 1, 'request event');
expect(metrics_hit(2) === 2, 'first hit');
expect(metrics_hit(3) === 5, 'hits accumulate');
expect(metrics_hit() === 6, 'default step');

try {
    metrics_hit(0);
    expect(false, 'zero accepted');
} catch (Exception $error) {
}

try {
    metrics_hit('2');
    expect(false, 'string accepted');
} catch (TypeError) {
}
ob_start();
phpinfo(INFO_MODULES);
expect(str_contains(ob_get_clean(), 'Requests served'), 'phpinfo row');

echo "PASS request-metrics sample\n";
