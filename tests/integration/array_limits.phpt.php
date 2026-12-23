<?php
// Recursive, deep, huge and object values are refused
declare(strict_types=1);
require __DIR__ . '/assert.php';

$loop = [];
$loop[0] = &$loop;
throwsMessage('nested too deeply', fn() => pas_describe($loop));
throwsMessage('size limit', fn() => pas_describe(range(1, 100001)));
throwsMessage('not supported', fn() => pas_describe([new stdClass()]));
