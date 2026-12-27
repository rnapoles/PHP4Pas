<?php

// Nullable, union and class types
declare(strict_types=1);

require __DIR__ . '/assert.php';

$types = new PhpExt\StubGen\TypeRenderer();
$of = fn (callable $f): string => $types->render((new ReflectionFunction($f))->getReturnType());

same('?int', $of(function (): ?int {}));
same('mixed', $of(function (): mixed {}));
same('\\ArrayObject', $of(function (): ArrayObject {}));
same('string|int', $of(function (): int|string {}));
same('', $of(function () {}));
