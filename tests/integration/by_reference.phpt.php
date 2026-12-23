<?php
// By-reference parameters update the caller's variables
declare(strict_types=1);
require __DIR__ . '/assert.php';

$a = [str_repeat('a', 3)];
$b = 7;
pas_swap($a, $b);
same(7, $a);
same(['aaa'], $b);
final class Box { public int $n = 1; public string $s = 'x'; }
$box = new Box();
$other = 5;
pas_swap($box->n, $other);
same(5, $box->n);
$caught = false;
try { pas_swap($box->n, $box->s); } catch (TypeError) { $caught = true; }
same(true, $caught);
same(5, $box->n);
