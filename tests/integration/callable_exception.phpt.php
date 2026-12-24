<?php
// A callback exception reaches the caller unchanged
declare(strict_types=1);
require __DIR__ . '/assert.php';

$calls = 0;
try {
    pas_map([1, 2, 3], function () use (&$calls) { $calls++; throw new LogicException("boom"); });
    same("thrown", "not thrown");
} catch (LogicException $e) {
    same("boom", $e->getMessage());
    same(null, $e->getPrevious());
}
same(1, $calls);
same([1], pas_map([1], fn($x) => $x));
