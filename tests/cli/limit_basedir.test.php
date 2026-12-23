<?php
// --basedir restricts file access, including look-alike directories
declare(strict_types=1);
require __DIR__ . '/assert.php';

$root = sys_get_temp_dir() . '/basedir' . bin2hex(random_bytes(6));
foreach (["$root/in", "$root/in2"] as $directory) {
    mkdir($directory, 0700, true);
    file_put_contents("$directory/f", 'ok');
}
$read = fn (string $file) => phprun('<?php echo @file_get_contents($f) ?: "denied";',
    "--basedir=$root/in", "f=$file")[1];
same('ok', $read("$root/in/f"));
same('denied', $read("$root/in2/f"));
foreach (["$root/in", "$root/in2"] as $directory) {
    unlink("$directory/f");
    rmdir($directory);
}
rmdir($root);
