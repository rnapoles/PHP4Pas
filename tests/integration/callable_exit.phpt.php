<?php
// exit inside a callback stops the script
declare(strict_types=1);
require __DIR__ . '/assert.php';

register_shutdown_function(fn() => exit(0));
pas_map([1], function () { exit; });
exit(1);
