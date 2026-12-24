<?php
// A closed or forged object raises
declare(strict_types=1);
require __DIR__ . '/assert.php';

$live = fn() => count(get_resources("pas native object"));
$path = tempnam(sys_get_temp_dir(), "pas");
$f = new PasFile($path);
$f->close();
throwsMessage("closed", fn() => $f->readLine());
$slot = new ReflectionProperty(PasFile::class, "__native");
$slot->setAccessible(true); // required by PHP 8.0
$slot->setValue($f, STDIN);
throwsMessage("closed", fn() => $f->readLine());
throwsMessage("closed", fn() => (new ReflectionClass(PasFile::class))->newInstanceWithoutConstructor()->readLine());
unlink($path);
