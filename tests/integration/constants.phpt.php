<?php
// The extension defines its constants
declare(strict_types=1);
require __DIR__ . '/assert.php';

same('1.0.0', PAS_VERSION);
same(93, PAS_MAX_TERMS);
same(true, PAS_NATIVE);
same(1.6180339887498949, PAS_GOLDEN_RATIO);
