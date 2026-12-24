<?php
// phpinfo() shows the module section, custom rows and INI settings
declare(strict_types=1);
require __DIR__ . '/assert.php';

ob_start();
phpinfo(INFO_MODULES);
$info = ob_get_clean();
same(true, str_contains($info, 'pas_sample support => enabled'));
same(true, str_contains($info, 'Requests served => 1'));
same(true, str_contains($info, 'pas_sample.greeting'));
