<?php
// pas_reverse is binary safe
declare(strict_types=1);
require __DIR__ . '/assert.php';

same("c\0a", pas_reverse("a\0c"));
same('', pas_reverse(''));
same(str_repeat('x', 100000), pas_reverse(str_repeat('x', 100000)));
