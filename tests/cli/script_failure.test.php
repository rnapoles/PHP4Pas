<?php
// A fatal script error gives exit code 1
declare(strict_types=1);
require __DIR__ . '/assert.php';

same(1, phprun('<?php missing();')[0]);
