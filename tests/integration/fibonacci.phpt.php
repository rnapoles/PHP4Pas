<?php
// pas_fibonacci returns a PHP array
declare(strict_types=1);
require __DIR__ . '/assert.php';

same([0, 1, 1, 2, 3], pas_fibonacci(5));
same([], pas_fibonacci(0));
throwsMessage('between', fn() => pas_fibonacci(-1));
