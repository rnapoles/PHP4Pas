<?php
// float parameters and results
declare(strict_types=1);
require __DIR__ . '/assert.php';

same(3.0, pas_scale(1.5));
same(6.0, pas_scale(2, 3));
same(INF, pas_scale(INF));
same(1.5, pas_average([1, 2]));
same(null, pas_average([]));
throwsMessage('must be of type float', fn() => pas_scale('1'));
