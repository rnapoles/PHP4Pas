# TPHPClass.ProduceInstance

Creates a PHP object of a `TPHPClass` from Pascal: factory functions, factory
methods, lists of objects and objects handed to PHP callbacks.

## API

```pascal
function TPHPClass.ProduceInstance: TPHPClassInstance;

TPHPClassInstance
  property Values[const Name: string]: Variant; default;  // declared properties
  function ToVariant: Variant;                            // the PHP object
  procedure AttachNative(Instance: TObject);              // needs NativeObject
```

## Rules

| Topic | Behaviour |
|---|---|
| Where | Inside `OnExecute` or `OnExecuteStatic` of an extension. |
| Constructor | `__construct` is **not** called. Set the state yourself. |
| Defaults | Every declared property starts with its default value. |
| Class | Always exactly that `TPHPClass`, even when called on a PHP subclass. |
| Ownership | You free the `TPHPClassInstance`. PHP owns the object. |
| Lifetime | Do not keep the instance, or a `Variant` holding the object, after the event returns. |
| Return | Use `ReturnValue := Item.ToVariant`. `$this` has no `ToVariant`. |
| Strict types | A function with `StrictTypes` cannot return an object. |
| Embedding | `TPHPLibrary` in a host application does not support it. |

## Lifetime

    Item := FProduct.ProduceInstance;   // object created, one reference (Item)
    ReturnValue := Item.ToVariant;      // the Variant holds it too
    Item.Free;                          // Item lets go
    // PHP receives the return value and takes its own reference

If you do not return or pass the object, it is destroyed when you free `Item`.
If creation or a later line raises, the `try..finally` releases it.

## Properties

`Values` uses the property's `PropertyType`:

| PropertyType | Pascal value |
|---|---|
| `ptString` | string (converted to UTF-8) |
| `ptInt` | integer, `Int64` |
| `ptFloat` | floating point |
| `ptBool` | Boolean |

* Names are case sensitive, as in PHP. An unknown name raises.
* Private and protected properties of the class itself can be set.
* Inherited public and protected properties can be set. A parent's private
  properties cannot, as in PHP.
* Static properties belong to the class; use `Statics` in a static method.
* A value that cannot be converted to the type (text for `ptInt`) raises, and PHP
  sees the generic "Internal extension error". Validate input first.

## Complete sample

The snippets below come from one module. Keep the class in a field so that
events can reach it, and write object setup in one place.

### Declaring the class

```pascal
FProduct := TPHPClass.Create(Self);
FProduct.PHPClassName := 'Product';
FProduct.Extension := FExtension;
Field(FProduct, 'name', ptString);   // helper: adds a TClassProperty
Field(FProduct, 'cents', ptInt);
```

`Field` is:

```pascal
procedure Field(Target: TPHPClass; const Name: string; Kind: TPhpType);
var
  Item: TClassProperty;
begin
  Item := Target.Properties.Add;
  Item.Name := Name;
  Item.PropertyType := Kind;
end;
```

### One place that builds objects

```pascal
function TGuideModule.NewProduct(const Name: string; Cents: Int64): Variant;
var
  Item: TPHPClassInstance;
begin
  Item := FProduct.ProduceInstance;
  try
    Item['name'] := Name;
    Item['cents'] := Cents;
    Result := Item.ToVariant;
  finally
    Item.Free;
  end;
end;
```

### Factory function

```pascal
procedure TGuideModule.One(Sender: TObject; Parameters: TFunctionParams;
  var ReturnValue: Variant);
begin
  ReturnValue := NewProduct('Keyboard', 4500);
end;
```

```php
$p = product_one();   // Product { name: "Keyboard", cents: 4500 }
```

### A list of objects

Units: `PhpExt.Core.PhpArray`, `PhpExt.Core.Arrays`,
`PhpExt.Components.VariantValues`.

```pascal
var
  Items: IPhpArray;
begin
  Items := NewPhpArray;
  Items.Append(FromVariant(NewProduct('Keyboard', 4500)));
  Items.Append(FromVariant(NewProduct('Mouse', 1900)));
  ReturnValue := ArrayToVariant(Items);
end;
```

```php
echo product_all()[1]->name;   // Mouse
```

An array holds at most 100 000 items.

### Passing an object to a callback

The function declares a `ptCallable` parameter named `visit`.

```pascal
ReturnValue := Parameters[0].Call([NewProduct('Monitor', 19900)]);
```

```php
echo product_each(fn(Product $x) => strtoupper($x->name));   // MONITOR
```

PHP may keep the object it received; it stays valid for PHP.

### A method that returns a changed copy

`discounted` is an instance method with an `int` parameter `percent`.

```pascal
procedure TGuideModule.Discounted(Sender: TObject; Instance: TPHPClassInstance;
  Parameters: TFunctionParams; var ReturnValue: Variant);
var
  Percent, Cents: Int64;
begin
  Percent := Parameters[0].Value;
  if (Percent < 0) or (Percent > 100) then
    raise EPhpExtension.Create('Percent must be between 0 and 100');
  Cents := Instance['cents'];
  ReturnValue := NewProduct(VarToStr(Instance['name']),
    Cents - Cents * Percent div 100);
end;
```

```php
echo $p->discounted(10)->cents;            // 4050
class Mine extends Product {}
get_class((new Mine())->discounted(0));    // "Product", not "Mine"
```

### A static factory

Set `Method.IsStatic := True` and assign `OnExecuteStatic`.

```pascal
procedure TGuideModule.Free_(Sender: TObject; Statics: TPHPPropertyValues;
  Parameters: TFunctionParams; var ReturnValue: Variant);
begin
  ReturnValue := NewProduct('Sticker', 0);
end;
```

```php
echo Product::free()->name;   // Sticker
```

### An object that wraps a Pascal resource

`LineReader` has `NativeObject := True` and a method `next`. `TLineSource` is your
own class holding a `TStringList` and a position. PHP frees it with the object.

```pascal
Reader := FReader.ProduceInstance;
try
  Reader.AttachNative(TLineSource.Create(VarToStr(Parameters[0].Value)));
  ReturnValue := Reader.ToVariant;
finally
  Reader.Free;
end;
```

```pascal
// LineReader::next
Source := TLineSource(Instance.Native(TLineSource));
if Source.Position >= Source.Lines.Count then
  Exit;   // returns null
ReturnValue := Source.Lines[Source.Position];
Inc(Source.Position);
```

```php
$r = reader_open("a\nb");
var_dump($r->next(), $r->next(), $r->next());   // "a", "b", null
```

`AttachNative` takes ownership even when it raises. The destructor must not call
back into PHP. `new LineReader` from PHP has nothing attached, so `next` raises.
Clones share the attached object.

## Errors

| Situation | What happens |
|---|---|
| Class has no `Extension`, or the module was not built | "Class X is not part of a module" |
| Called in a unit test, outside PHP | "Objects can only be created inside PHP" (for a built module) |
| Unknown property name | "Unknown property x" |
| `ToVariant` on `$this` | "Only a produced instance can be returned" |
| `raise EPhpExtension.Create(...)` | PHP receives an exception with your message |

## Common mistakes

* Storing the returned `Variant` in a field to reuse later. Build a new object
  for each call, or let PHP keep it.
* Expecting `__construct` validation to run. Move shared validation into the
  Pascal helper that builds the object.
* Forgetting `try..finally` around the instance.

## Testing

Creating objects needs the engine, so test it from PHP. A leak check:

```php
$weak = WeakReference::create(product_one());
assert($weak->get() === null);
```

A runnable project is in `samples/phpclass/support-tickets` (`make test-samples`).

## Migrating from PHP4Delphi

The old `ProduceInstance(AValue: pzval)` filled a zval you supplied. Now you ask
for an instance, set its properties and return `ToVariant`. Property types are
declared and enforced by PHP, and no `TSRMLS` handling is needed.
