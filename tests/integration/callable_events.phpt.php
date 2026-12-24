<?php
// PasEvents keeps a handler and lets PHP collect it
declare(strict_types=1);
require __DIR__ . '/assert.php';

$events = new PasEvents();
same(null, $events->emit(1));
$events->on(fn(string $name) => "hi $name");
same("hi Ana", $events->emit("Ana"));
class Probe { static int $freed = 0; function __destruct() { self::$freed++; } }
(function () {
    $e = new PasEvents();
    $probe = new Probe();
    $e->on(fn() => [$e, $probe]);
})();
gc_collect_cycles();
same(1, Probe::$freed);
