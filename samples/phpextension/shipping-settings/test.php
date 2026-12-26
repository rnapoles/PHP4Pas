<?php
declare(strict_types=1);

function expect(bool $ok, string $what): void
{
    if (!$ok) {
        fwrite(STDERR, "FAIL $what\n");
        exit(1);
    }
}

expect(PAS_SHIPPING_API === 1, 'constant');
// run with -d pas_shipping.free_from_cents=20000
expect(ini_get('pas_shipping.free_from_cents') === '20000', 'command line value');
expect(shipping_cost(19999) === 9900, 'default rate');
expect(shipping_cost(20000) === 0, 'free from the configured total');
expect(ini_set('pas_shipping.flat_rate_cents', '100') === '9900', 'ini_set');
expect(shipping_cost(1) === 100, 'changed at run time');

echo "PASS shipping-settings sample\n";
