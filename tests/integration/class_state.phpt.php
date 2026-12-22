<?php
// Methods keep state per object
declare(strict_types=1);
require __DIR__ . '/assert.php';

$a = new PasCounter(5);
$b = new PasCounter(0);
same(8, $a->increment(3));
same(8, $a->value());
same(0, $b->value());
$c = clone $a;
$c->increment(1);
same(8, $a->value());
