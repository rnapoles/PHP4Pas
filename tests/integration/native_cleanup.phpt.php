<?php
// The native object is freed with the PHP object
declare(strict_types=1);
require __DIR__ . '/assert.php';

$live = fn() => count(get_resources("pas native object"));
$path = tempnam(sys_get_temp_dir(), "pas");
$a = new PasFile($path);
same(1, $live());
$b = clone $a;
unset($a);
same(1, $live());
unset($b);
same(0, $live());
$cycle = new class($path) extends PasFile { public object $self; };
$cycle->self = $cycle;
unset($cycle);
gc_collect_cycles();
same(0, $live());
unlink($path);
