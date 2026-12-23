<?php
// Bad input gives exit code 2
declare(strict_types=1);
require __DIR__ . '/assert.php';

same(2, phprun('<?php echo 1;', 'bad name=1')[0]);
[, $binary] = $_SERVER['argv'];
$process = proc_open([$binary], [2 => ['pipe', 'w']], $pipes);
stream_get_contents($pipes[2]);
same(2, proc_close($process));
