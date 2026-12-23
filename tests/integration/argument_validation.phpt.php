<?php
// Wrong arity and wrong types raise exceptions
declare(strict_types=1);
require __DIR__ . '/assert.php';

throwsMessage('expects at least 2', fn() => pas_add(1));
throwsMessage('expects at most 1', fn() => pas_reverse('a', 'b'));
throwsMessage('must be of type int', fn() => pas_add('1', 2));
throwsMessage('must be of type array', fn() => pas_sum(null));
