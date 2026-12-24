<?php
// Bad arguments raise InvalidArgumentException
declare(strict_types=1);
require __DIR__ . '/assert.php';

try { pas_add(PHP_INT_MAX, 1); exit(1); }
catch (InvalidArgumentException $e) { same('Integer overflow', $e->getMessage()); }
