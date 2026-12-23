<?php
// Script output reaches stdout
declare(strict_types=1);
require __DIR__ . '/assert.php';

same([0, 'hi'], phprun('<?php echo "hi";'));
