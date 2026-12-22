<?php
// pas_sum
declare(strict_types=1);
require __DIR__ . '/assert.php';

same(6, pas_sum([1, 2, 3]));
same(3, pas_sum(['x' => 1, 'y' => 2]));
same(0, pas_sum([]));
$n = 4;
$refs = [&$n, 1];
same(5, pas_sum($refs));
throwsMessage('only int', fn() => pas_sum([1, '2']));
