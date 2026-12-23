<?php
// pepatch copies the linker version between PE images.
// Usage: php test_pepatch.php <pepatch executable>
declare(strict_types=1);

function image(int $major, int $minor): string
{
    $dos = 'MZ' . str_repeat("\0", 58) . pack('V', 64);
    return $dos . "PE\0\0" . str_repeat("\0", 20) . pack('vCC', 0x20B, $major, $minor) . str_repeat("\0", 16);
}

$target = tempnam(sys_get_temp_dir(), 'pe');
$reference = tempnam(sys_get_temp_dir(), 'pe');
file_put_contents($target, image(3, 22));
file_put_contents($reference, image(14, 44));
exec(escapeshellarg($argv[1]) . ' ' . escapeshellarg($target) . ' ' . escapeshellarg($reference), $out, $status);
$ok = $status === 0 && file_get_contents($target) === image(14, 44);
unlink($target);
unlink($reference);
echo $ok ? "PASS pepatch\n" : "FAIL pepatch\n";
exit($ok ? 0 : 1);
