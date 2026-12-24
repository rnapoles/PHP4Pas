<?php
// A fatal error in a callback ends the script cleanly
declare(strict_types=1);
require __DIR__ . '/assert.php';

ini_set("display_errors", "0");
register_shutdown_function(function () {
    same(true, str_contains(error_get_last()["message"] ?? "", "Allowed memory size"));
    echo "";
    exit(0);
});
ini_set("memory_limit", "16M");
pas_map([1], fn() => pas_map([1], fn() => str_repeat("a", 100_000_000)));
exit(1);
