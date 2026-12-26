<?php
declare(strict_types=1);

function expect(bool $ok, string $what): void
{
    if (!$ok) {
        fwrite(STDERR, "FAIL $what\n");
        exit(1);
    }
}

$cash = new Payment();
$card = new CardPayment();
expect($card instanceof Payment && $card instanceof Chargeable, 'hierarchy');
expect($cash->charge(1000) === 1000, 'parent method');
expect($card->charge(1000) === 1030, 'override');
expect(Payment::CURRENCY === 'MXN' && CardPayment::CURRENCY === 'MXN', 'constant');
expect(Payment::refund() === 1 && CardPayment::refund() === 2, 'static state');
expect((new ReflectionMethod(Payment::class, 'refund'))->isStatic(), 'static');

class Voucher implements Chargeable
{
    public function charge(mixed $cents): mixed
    {
        return 0;
    }
}
expect((new Voucher()) instanceof Chargeable, 'PHP implements the interface');

echo "PASS payments sample\n";
