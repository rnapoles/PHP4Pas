<?php
// PasFile honours open_basedir and refuses wrappers
declare(strict_types=1);
require __DIR__ . '/assert.php';

throwsMessage("absolute local path", fn() => new PasFile("relative.txt"));
throwsMessage("absolute local path", fn() => new PasFile("php://memory"));
ini_set("open_basedir", __DIR__);
// absolute on every platform and outside the allowed directory
$outside = dirname(__DIR__) . DIRECTORY_SEPARATOR . "outside.txt";
throwsMessage("open_basedir", fn() => @new PasFile($outside));
