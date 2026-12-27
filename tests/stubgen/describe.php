<?php

// Prints the public API of symbols starting with "Pas" or "pas_", taken from a
// loaded extension or from a required stub.
declare(strict_types=1);

if (isset($argv[1])) {
    require $argv[1];
}
require __DIR__ . '/../../tools/stubgen/autoload.php';

$types = new PhpExt\StubGen\TypeRenderer();
$literals = new PhpExt\StubGen\LiteralRenderer();
$functions = new PhpExt\StubGen\FunctionRenderer($types, $literals);
$classes = new PhpExt\StubGen\ClassRenderer($functions, $types, $literals);

$lines = [];
foreach (array_merge(get_declared_classes(), get_declared_interfaces()) as $name) {
    if (str_starts_with($name, 'Pas')) {
        $lines[] = $classes->render(new ReflectionClass($name));
    }
}
foreach (get_defined_functions() as $group) {
    foreach ($group as $name) {
        if (str_starts_with($name, 'pas_')) {
            $lines[] = $functions->signature(new ReflectionFunction($name));
        }
    }
}
sort($lines);
echo implode("\n", $lines);
