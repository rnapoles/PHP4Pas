/// Setup and teardown hooks of a module.
unit PhpExt.Core.ModuleLifecycle;

{$I ../PhpExt.inc}

interface

type
  /// A request hook runs once per PHP request, a module hook once per process.
  IModuleLifecycle = interface
    ['{3E1D2C75-9B0A-4F0E-8C55-6A1F0B9D7E21}']
    procedure ModuleStartup;
    procedure ModuleShutdown;
    procedure RequestStartup;
    procedure RequestShutdown;
  end;

implementation

end.
