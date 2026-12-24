<?php
// Specific exception classes can be caught
declare(strict_types=1);
require __DIR__ . '/assert.php';

$caught = null;
try { new PasRectangle(0, 1); } catch (PasDimensionException $e) { $caught = $e; }
same('Sides must be positive', $caught->getMessage());
same(1, $caught->getCode());
same(true, $caught instanceof PasShapeException);
same(true, $caught instanceof RuntimeException);
class Mine extends PasDimensionException {}
same(true, new Mine() instanceof PasShapeException);
