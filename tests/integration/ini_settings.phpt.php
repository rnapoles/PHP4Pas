<?php
// INI settings have defaults, access levels and take effect
declare(strict_types=1);
require __DIR__ . '/assert.php';

same('Hello', ini_get('pas_sample.greeting'));
same('256', ini_get('pas_sample.max_name'));
same(false, ini_set('pas_sample.max_name', '10'));
ini_set('pas_sample.greeting', 'Hola');
same('Hola, Ana!', pas_greet('Ana'));
