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

echo "PASS invoice sample\n";
