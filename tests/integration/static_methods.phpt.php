<?php
// Static methods and private static state
declare(strict_types=1);
require __DIR__ . '/assert.php';

$n = PasRectangle::register();
same($n + 1, PasRectangle::register());
same($n + 2, PasSquare::register());
same(true, (new ReflectionMethod('PasRectangle', 'register'))->isStatic());
