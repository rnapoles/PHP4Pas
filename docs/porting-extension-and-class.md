# Porting TPHPExtension and TPHPClass

| PHP4Delphi | New unit (`PhpExt.`) |
|---|---|
| `TPHPExtension` | `Components.PHPExtension`, `ExtensionBuilder`, `ExtensionEntry` |
| module events | `Components.ExtensionLifecycle`, `ExtensionInfo` |
| `TPHPClass` | `Components.PHPClass` |
| `TClassProperty`, `TClassProperties` | `Components.ClassProperty`, `ClassProperties` |
| `TPHPClassMethod`, `TPHPClassMethods` | `Components.PHPClassMethod`, `PHPClassMethods` |
| `TPHPClassInstance` | `Components.PHPClassInstance` |
| `TPHPClass.ProduceInstance` | `Components.PHPClass`, `Core.ObjectFactory`, `Zend.ObjectFactory` |
| class registration | `Core.ClassDefinition`, `ClassRegistry`, `ClassValidator` |

## Differences to adapt when migrating
* Set `TPHPClass.Extension`; classes are no longer found by component ownership.
* The library's `get_module` calls `GetExtensionModule` with a factory function.
* Properties have a `PropertyType` (string, int, float, bool) that PHP enforces.
* `OnExecute` receives a `TPHPClassInstance`, valid during that call only.
* Parameters are required unless `Optional` is set. An omitted argument gets
  `DefaultValue` (or null with `DefaultIsNull`) and `Supplied` is False. This
  also applies to `TPHPLibrary`.
* The `Parameters` passed to `OnExecute` is a copy made for that call and freed
  afterwards: do not keep a reference to it. Read values from it, not from
  `Sender`'s `Parameters`, which only declares names and types. This also
  applies to `TPHPLibrary`. Your own fields are still shared between calls.
* `OnModuleInfo` receives an `IInfoTable` and adds rows to the standard table.
* Events have no `TSRMLS` argument.

## Classes, interfaces and settings
* Bases are referenced by name and must belong to the same module. PHP's own
  interfaces, such as `Countable`, cannot be implemented.
* Component parameters and results are `mixed`, so a PHP class implementing a
  `TPHPInterface` must declare `mixed` types.
* A private parent property is visible only to the parent's methods.
* INI names start with `<ModuleName>.`.
* Static properties are reachable from static methods only.

## ProduceInstance
The legacy procedure filled a `pzval`. It now returns a `TPHPClassInstance`:

    Item := TicketClass.ProduceInstance;
    try
      Item['title'] := 'Printer is down';
      ReturnValue := Item.ToVariant;
    finally
      Item.Free;
    end;

It works inside `OnExecute` of an extension and does not call `__construct`.
Neither the instance nor a `Variant` holding the object may be kept after the
call. A function with `StrictTypes` cannot return it, because there is no object
return type. `TPHPLibrary` in an embedding host does not support it.
See [produce-instance.md](produce-instance.md) and `samples/phpclass/support-tickets`.

## Not ported
`TPHPApplication` and its module pooling, `OnActivation`, `OnDeactivation`,
`ModuleType`, the `About` property and `.dfm` design-time modules as the extension entry point.
The samples create the components in code.

## Native objects
Set `TPHPClass.NativeObject`, then use `AttachNative`, `Native(AClass)`,
`HasNative` and `ReleaseNative` on the instance. PHP frees the object with the
last PHP object that holds it. Only the declaring class's methods reach it, and
clones share it. See `samples/nativeobject/journal`.

## Arrays and callables
Give a parameter `ParamType` `ptArray` or `ptCallable` and read `AsArray` or
`AsCallable` (`Value` stays null). `Call` invokes the callable with variants.
Return an array with `ArrayToVariant` or a one-dimensional variant array.
Callables are valid only during the call that received them; to keep one, use
`Instance.PhpObject.SetCallable`. Returning a callable is not supported.
See `samples/collections/order-report`.
