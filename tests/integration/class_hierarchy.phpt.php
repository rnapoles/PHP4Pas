<?php
// Pascal classes extend each other; PHP extends them
declare(strict_types=1);
require __DIR__ . '/assert.php';

$s = new PasSquare(3);
same(true, $s instanceof PasRectangle);
same(9.0, $s->area());
class Named extends PasSquare {}
same(4.0, (new Named(2))->area());
