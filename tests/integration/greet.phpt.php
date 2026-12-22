<?php
// pas_greet keeps bytes intact
declare(strict_types=1);
require __DIR__ . '/assert.php';

same('Hello, José %s!', pas_greet('José %s'));
throwsMessage('too long', fn() => pas_greet(str_repeat('a', 257)));
