<?php
// Repeated calls do not grow PHP memory
declare(strict_types=1);
require __DIR__ . '/assert.php';

$run = function (int $times): void {
    for ($i = 0; $i < $times; $i++) {
        pas_reverse('abcdef');
        pas_fibonacci(20);
        try { pas_add(PHP_INT_MAX, 1); } catch (Exception) {}
    }
};
$run(100);
$before = memory_get_usage();
$run(50000);
same(true, memory_get_usage() - $before < 65536);
