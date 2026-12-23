<?php
// UTF-8 in scripts and arguments is preserved
declare(strict_types=1);
require __DIR__ . '/assert.php';

same([0, 'José ñ 日本 6'], phprun('<?php echo "José $v ", strlen($v) - 3;', 'v=ñ 日本'));
