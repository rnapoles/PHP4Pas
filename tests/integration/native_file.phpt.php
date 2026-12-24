<?php
// PasFile writes and reads
declare(strict_types=1);
require __DIR__ . '/assert.php';

$live = fn() => count(get_resources("pas native object"));
$path = tempnam(sys_get_temp_dir(), "pas");
$out = new PasFile($path, "w");
same(4, $out->write("x\ny\n"));
$out->close();
$in = new PasFile($path);
same("x", $in->readLine());
same("y", $in->readLine());
same(null, $in->readLine());
$in->close(); // Windows cannot delete an open file
unlink($path);
