<?php
// PHP code can extend a Pascal class
declare(strict_types=1);
require __DIR__ . '/assert.php';

class Twice extends PasCounter { public function twice(int $by): int { $this->increment($by); return $this->increment($by); } }
same(5, (new Twice(1))->twice(2));
same(true, (new ReflectionClass("PasCounter"))->isInternal());
