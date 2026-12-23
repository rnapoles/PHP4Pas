<?php
// Types, defaults and by-reference flags are declared
declare(strict_types=1);
require __DIR__ . '/assert.php';

$f = new ReflectionFunction('pas_greet');
same(0, $f->getNumberOfRequiredParameters());
same('?string', (string) $f->getParameters()[0]->getType());
same(false, $f->getParameters()[1]->getDefaultValue());
same('string', (string) $f->getReturnType());
same('?float', (string) (new ReflectionFunction('pas_average'))->getReturnType());
same('void', (string) (new ReflectionFunction('pas_swap'))->getReturnType());
same(true, (new ReflectionFunction('pas_swap'))->getParameters()[0]->isPassedByReference());
same('int', (string) (new ReflectionMethod('PasCounter', 'value'))->getReturnType());
