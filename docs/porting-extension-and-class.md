# Porting TPHPExtension and TPHPClass

| PHP4Delphi | New unit (`PhpExt.`) |
|---|---|
| `TPHPExtension` | `Components.PHPExtension`, `ExtensionBuilder`, `ExtensionEntry` |
| module events | `Components.ExtensionLifecycle`, `ExtensionInfo` |
| `TPHPClass` | `Components.PHPClass` |
| `TClassProperty`, `TClassProperties` | `Components.ClassProperty`, `ClassProperties` |
| `TPHPClassMethod`, `TPHPClassMethods` | `Components.PHPClassMethod`, `PHPClassMethods` |
| `TPHPClassInstance` | `Components.PHPClassInstance` |
| class registration | `Core.ClassDefinition`, `ClassRegistry`, `ClassValidator` |

## Differences to adapt when migrating
* Set `TPHPClass.Extension`; classes are no longer found by component ownership.
* The library's `get_module` calls `GetExtensionModule` with a factory function.
* Properties have a `PropertyType` (string, int, float, bool) that PHP enforces.
* `OnExecute` receives a `TPHPClassInstance`, valid during that call only.
* Method and function parameters are all required.
* `Parameters[i].Value` is shared per method: read it before calling back into
  PHP, because a recursive call overwrites it.
* `OnModuleInfo` receives an `IInfoTable` and adds rows to the standard table.
* Events have no `TSRMLS` argument.

## Not ported
`TPHPApplication` and its module pooling, `OnActivation`, `OnDeactivation`,
`ModuleType`, the `About` property, `ProduceInstance` (creating an object from
Pascal) and `.dfm` design-time modules as the extension entry point.
The samples create the components in code.
