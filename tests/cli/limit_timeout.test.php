<?php
// A busy script is stopped by --timeout and cannot raise it
declare(strict_types=1);
require __DIR__ . '/assert.php';

// --eval applies to the in-process engines only
$modes = preg_match('/\.(so|dll)/i', $_SERVER['argv'][2]) ? ['', '--eval'] : [''];
foreach ($modes as $mode) {
    $options = array_values(array_filter([$mode, '--timeout=1']));
    [$status, $output] = phprun('<?php while (true) {}', ...$options);
    same(1, $status);
    same(1, phprun('<?php set_time_limit(0);', ...$options)[0]);
}
