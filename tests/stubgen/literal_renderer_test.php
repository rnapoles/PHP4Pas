<?php

// Values are written as PHP source
declare(strict_types=1);

require __DIR__ . '/assert.php';

$literals = new PhpExt\StubGen\LiteralRenderer();

same('null', $literals->render(null));
same('2.0', $literals->render(2.0));
same("'it\\'s'", $literals->render("it's"));
same('[1, 2]', $literals->render([1, 2]));
same("['a' => false]", $literals->render(['a' => false]));
