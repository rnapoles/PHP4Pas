<?php
// Methods validate arguments and overflow
declare(strict_types=1);
require __DIR__ . '/assert.php';

throwsMessage("expects exactly 1", fn() => new PasCounter());
throwsMessage("overflow", fn() => (new PasCounter(PHP_INT_MAX))->increment(1));
same(0, (new ReflectionClass("PasCounter"))->newInstanceWithoutConstructor()->value());
