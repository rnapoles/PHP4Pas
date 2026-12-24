<?php
// PasFile accepts forward slashes in absolute paths on every platform
declare(strict_types=1);
require __DIR__ . '/assert.php';

$path = tempnam(sys_get_temp_dir(), "pas");
$file = new PasFile(str_replace('\\', '/', $path), "w");
same(1, $file->write("x"));
$file->close();
same("x", file_get_contents($path));
unlink($path);
