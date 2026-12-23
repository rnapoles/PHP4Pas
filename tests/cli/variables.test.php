<?php
// name=value arguments become PHP variables
declare(strict_types=1);
require __DIR__ . '/assert.php';

same([0, "a=b; O'Hara \$x"], phprun('<?php echo $v;', "v=a=b; O'Hara \$x"));
