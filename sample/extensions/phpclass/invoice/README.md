# Invoice

`TPHPClass` with typed properties, a constructor and methods.

    make test-samples

```php
$invoice = new Invoice("Ana", 16);
$invoice->addLine(1999, 3);   // unit price in cents, quantity
echo $invoice->total();       // cents, tax included
```
