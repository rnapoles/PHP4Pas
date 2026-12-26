<?php
declare(strict_types=1);

function expect(bool $ok, string $what): void
{
    if (!$ok) {
        fwrite(STDERR, "FAIL $what\n");
        exit(1);
    }
}

$invoice = new Invoice('Ana', 16);
$invoice->addLine(1999, 3);
$invoice->addLine(500, 1);
expect($invoice->customer === 'Ana', 'customer');
expect($invoice->total() === 7537, 'total with tax');

$other = new Invoice('Bo', 0);
expect($other->total() === 0, 'instances are independent');

try {
    $other->addLine(-1, 1);
    expect(false, 'negative price accepted');
} catch (Exception $error) {
    expect(str_contains($error->getMessage(), 'out of range'), 'message');
}

try {
    $invoice->customer = [];
    expect(false, 'property type not enforced');
} catch (TypeError) {
}

$short = new Invoice('Cy');
$short->addLine(100);
expect($short->total() === 116, 'default tax and quantity');

$named = new Invoice(customer: 'Di');
$named->addLine(unitCents: 100);
expect($named->total() === 116, 'named arguments');

$quantity = (new ReflectionMethod(Invoice::class, 'addLine'))->getParameters()[1];
expect($quantity->isOptional() && $quantity->getDefaultValue() === 1, 'reflection default');

try {
    $invoice->addLine('1', 1);
    expect(false, 'string accepted for int');
} catch (TypeError) {
}
expect((string) (new ReflectionMethod('Invoice', 'total'))->getReturnType() === 'int', 'reflection');

try {
    $invoice->addLine();
    expect(false, 'missing argument accepted');
} catch (ArgumentCountError) {
}

echo "PASS invoice sample\n";
