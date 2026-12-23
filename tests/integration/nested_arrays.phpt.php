<?php
// Associative, nested and mixed arrays round-trip
declare(strict_types=1);
require __DIR__ . '/assert.php';

$data = ['name' => 'x', 5 => [true, null, 1.5, ["a\0b" => 's']], 'empty' => [], -3 => false];
$report = pas_describe($data);
same(4, $report['count']);
same(['name', 5, 'empty', -3], $report['keys']);
same($data, $report['data']);
$shared = [1];
same([[1], [1]], pas_describe([&$shared, $shared])['data']);
