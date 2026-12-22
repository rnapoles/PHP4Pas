<?php
// pas_add
declare(strict_types=1);
require __DIR__ . '/assert.php';

same(5, pas_add(2, 3));
same(5, PAS_ADD(2, 3));
throwsMessage('overflow', fn() => pas_add(PHP_INT_MAX, 1));
