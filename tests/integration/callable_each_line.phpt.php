<?php
// eachLine iterates, stops and survives close
declare(strict_types=1);
require __DIR__ . '/assert.php';

$live = fn() => count(get_resources("pas native object"));
$path = tempnam(sys_get_temp_dir(), "pas");
file_put_contents($path, "1\n2\n3\n");
$seen = [];
same(2, (new PasFile($path))->eachLine(function (string $l) use (&$seen) { $seen[] = $l; return $l !== "2"; }));
same(["1", "2"], $seen);
$f = new PasFile($path);
same(1, $f->eachLine(function () use ($f) { $f->close(); }));
same(0, $live());
unlink($path);
