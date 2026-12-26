# Invoice

`TPHPClass` with typed properties, a constructor and methods.

    make test-samples

```php
$invoice = new Invoice("Ana");   // tax percent defaults to 16
$invoice->addLine(1999, 3);   // unit price in cents, quantity (default 1)
echo $invoice->total();       // cents, tax included
```
