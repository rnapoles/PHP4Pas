<?php
// Recursive callbacks are limited
declare(strict_types=1);
require __DIR__ . '/assert.php';

$f = function (int $n) use (&$f) { return pas_map([$n + 1], $f); };
throwsMessage("nested too deeply", fn() => $f(0));
