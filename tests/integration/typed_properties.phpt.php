<?php
// Public typed properties
declare(strict_types=1);
require __DIR__ . '/assert.php';

$r = new PasRectangle(2, 3);
same(2.0, $r->width);
$r->width = 5;
same(15.0, $r->area());
same(null, $r->label);
$r->label = 'box';
same('box', $r->label);
try { $r->width = 'wide'; exit(1); } catch (TypeError) {}
same('float', (string) (new ReflectionProperty('PasRectangle', 'width'))->getType());
same('?string', (string) (new ReflectionProperty('PasRectangle', 'label'))->getType());
