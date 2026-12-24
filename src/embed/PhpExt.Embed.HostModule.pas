/// A module the host application adds to the engine it embeds.
unit PhpExt.Embed.HostModule;

{$I ../PhpExt.inc}

interface

type
  IPhpHostModule = interface
    ['{C2B8F4A1-7D36-4E9A-B5C0-8F1E2D3A4B56}']
    /// The zend_module_entry, built once. Raises when this build does not fit.
    function ModuleEntry(VersionId: Cardinal; ThreadSafe: Boolean): Pointer;
  end;

implementation

end.
