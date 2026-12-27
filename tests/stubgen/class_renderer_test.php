<?php

// Only the members declared by the class are written
declare(strict_types=1);

require __DIR__ . '/assert.php';

class Base
{
    public const INHERITED = 1;

    public function inherited(): void
    {
    }
}

final class Child extends Base implements Countable
{
    public const OWN = 2;
    public static int $total = 0;
    private int $hidden = 0;

    public function count(): int
    {
        return 0;
    }
}

$types = new PhpExt\StubGen\TypeRenderer();
$literals = new PhpExt\StubGen\LiteralRenderer();
$renderer = new PhpExt\StubGen\ClassRenderer(
    new PhpExt\StubGen\FunctionRenderer($types, $literals),
    $types,
    $literals
);

$expected = <<<'PHP'
final class Child extends \Base implements \Countable
{
    public const OWN = 2;

    public static int $total = 0;

    public function count(): int {}
}

PHP;

same(str_replace("\r\n", "\n", $expected), $renderer->render(new ReflectionClass('Child')));
