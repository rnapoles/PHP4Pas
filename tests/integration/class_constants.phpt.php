<?php
// Constants of classes and interfaces
declare(strict_types=1);
require __DIR__ . '/assert.php';

same('cm', PasShape::UNIT);
same('cm', PasSquare::UNIT);
same(4, PasRectangle::SIDES);
