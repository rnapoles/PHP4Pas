<?php
// pas_map accepts every callable form
declare(strict_types=1);
require __DIR__ . '/assert.php';

same(["a" => 2, 5 => 4], pas_map(["a" => 1, 5 => 2], fn(int $x) => $x * 2));
same(["A"], pas_map(["a"], "strtoupper"));
class M { static function inc(int $x): int { return $x + 1; } }
same([2], pas_map([1], [M::class, "inc"]));
same([2], pas_map([1], "M::inc"));
throwsMessage("not callable", fn() => pas_map([1], "no_such_function"));
