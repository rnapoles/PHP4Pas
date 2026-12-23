<?php
// Methods validate arguments and overflow
declare(strict_types=1);
require __DIR__ . '/assert.php';

same(1, (new PasCounter())->increment());
throwsMessage('at most 1', fn() => new PasCounter(1, 2));
throwsMessage('must be of type int', fn() => new PasCounter('1'));
throwsMessage('overflow', fn() => (new PasCounter(PHP_INT_MAX))->increment(1));
