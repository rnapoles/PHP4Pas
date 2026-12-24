<?php
// Interfaces implemented by Pascal and PHP classes
declare(strict_types=1);
require __DIR__ . '/assert.php';

same(true, (new ReflectionClass('PasShape'))->isInterface());
same(true, new PasRectangle(1, 2) instanceof PasShape);
class Dot implements PasShape { public function area(): float { return 0.0; } }
same(0.0, (new Dot())->area());
