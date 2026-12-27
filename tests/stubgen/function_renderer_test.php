<?php

// Parameters keep references, variadics and defaults
declare(strict_types=1);

require __DIR__ . '/assert.php';

function sample(int &$a, ?string $b = null, float ...$rest): void
{
}

$renderer = new PhpExt\StubGen\FunctionRenderer(
    new PhpExt\StubGen\TypeRenderer(),
    new PhpExt\StubGen\LiteralRenderer()
);

same(
    'function sample(int &$a, ?string $b = null, float ...$rest): void',
    $renderer->signature(new ReflectionFunction('sample'))
);
