<?php
declare(strict_types=1);

function expect(bool $ok, string $what): void
{
    if (!$ok) {
        fwrite(STDERR, "FAIL $what\n");
        exit(1);
    }
}

expect(order_total([100, 250]) === 350, 'sum');
expect(order_total([1000], fn(int $sum) => intdiv($sum * 9, 10)) === 900, 'discount');
expect(order_total([], null) === 0, 'empty');

$orders = [['city' => 'Cancun', 'id' => 1], ['city' => 'Merida', 'id' => 2], ['city' => 'Cancun', 'id' => 3]];
$groups = order_group($orders, fn(array $order) => $order['city']);
expect(array_keys($groups) === ['Cancun', 'Merida'], 'group order');
expect(array_column($groups['Cancun'], 'id') === [1, 3], 'group members');

try {
    order_group($orders, fn() => throw new DomainException('stop'));
    expect(false, 'callback exception lost');
} catch (DomainException) {
}

try {
    order_total('no');
    expect(false, 'string accepted as array');
} catch (InvalidArgumentException | TypeError) {
}

echo "PASS order-report sample\n";
