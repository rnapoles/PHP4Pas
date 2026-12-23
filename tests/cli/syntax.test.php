<?php
// --lint compiles the script without running it
declare(strict_types=1);
require __DIR__ . '/assert.php';

[$status, $output] = phprun('<?php echo "ran";', '--lint');
same(0, $status);
same(false, str_contains($output, 'ran'));
same(1, phprun('<?php echo (;', '--lint')[0]);
