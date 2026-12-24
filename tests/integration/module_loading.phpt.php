<?php
// The module registers its functions and parameter names
declare(strict_types=1);
require __DIR__ . '/assert.php';

same(true, extension_loaded('pas_sample'));
same(10, count(get_extension_funcs('pas_sample')));
same('b', (new ReflectionFunction('pas_add'))->getParameters()[1]->getName());
