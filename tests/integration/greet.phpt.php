<?php
// Optional, nullable and named arguments
declare(strict_types=1);
require __DIR__ . '/assert.php';

same('Hello, World!', pas_greet());
same('Hello, World!', pas_greet(null));
same('HELLO, ANA!', pas_greet('Ana', true));
same('HELLO, WORLD!', pas_greet(shout: true));
same('Hello, José %s!', pas_greet('José %s'));
throwsMessage('too long', fn() => pas_greet(str_repeat('a', 257)));
