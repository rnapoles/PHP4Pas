<?php
declare(strict_types=1);

function expect(bool $ok, string $what): void
{
    if (!$ok) {
        fwrite(STDERR, "FAIL $what\n");
        exit(1);
    }
}

function throws(callable $call, string $what): void
{
    try {
        $call();
    } catch (Exception $error) {
        return;
    }
    expect(false, $what);
}

$path = tempnam(sys_get_temp_dir(), 'journal');
$journal = new Journal($path);
expect($journal->append('one') === 1, 'first line');
expect($journal->append('two') === 2, 'state is kept in the object');
throws(fn() => $journal->append("a\nb"), 'line break accepted');

$copy = clone $journal;
$journal->close();
throws(fn() => $journal->append('late'), 'closed object accepted a line');
expect($copy->append('three') === 3, 'a clone shares the object');
unset($copy);

expect(file_get_contents($path) === "one\ntwo\nthree\n", 'file content');
throws(fn() => new Journal('relative.log'), 'relative path accepted');

for ($i = 0; $i < 2000; $i++) {
    new Journal($path);   // destroyed at once; leaked handles would exhaust the limit
}
unlink($path);
echo "PASS journal sample\n";
