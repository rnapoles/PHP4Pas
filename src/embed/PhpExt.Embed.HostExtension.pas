/// Exposes application functions and classes to embedded scripts (PHP 8.0+).
unit PhpExt.Embed.HostExtension;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.ModuleDefinition, PhpExt.Embed.HostModule;

type
  /// Declare everything through Definition before creating the engine.
  THostExtension = class(TInterfacedObject, IPhpHostModule)
  private
    FDefinition: TModuleDefinition;
    FEntry: Pointer;
  public
    constructor Create(const Name: AnsiString = 'pas_host';
      const Version: AnsiString = '1.0.0');
    destructor Destroy; override;
    function ModuleEntry(VersionId: Cardinal; ThreadSafe: Boolean): Pointer;
    property Definition: TModuleDefinition read FDefinition;
  end;

implementation

uses
  PhpExt.Zend.Abi, PhpExt.Zend.Binding, PhpExt.Embed.EmbedError;

constructor THostExtension.Create(const Name, Version: AnsiString);
begin
  inherited Create;
  FDefinition := TModuleDefinition.Create(Name, Version);
end;

destructor THostExtension.Destroy;
begin
  FDefinition.Free;
  inherited;
end;

function THostExtension.ModuleEntry(VersionId: Cardinal; ThreadSafe: Boolean): Pointer;
const
  { typed, so that no compiler folds the comparison with 0 below }
  BuiltFor: Cardinal = {$IF DEFINED(PHP80)}800{$ELSEIF DEFINED(PHP81)}801
    {$ELSEIF DEFINED(PHP82)}802{$ELSEIF DEFINED(PHP83)}803{$ELSEIF DEFINED(PHP84)}804
    {$ELSEIF DEFINED(PHP85)}805{$ELSEIF DEFINED(PHP86)}806{$ELSE}0{$IFEND};
begin
  { a layout mismatch would corrupt memory, so refuse before PHP sees it }
  if (BuiltFor = 0) or (VersionId div 100 <> BuiltFor) or
    (ThreadSafe <> (PhpZts = 1)) then
    raise EPhpEmbed.Create(
      'Host functions need PHP 8.0 to 8.6 matching PHP_DEF and PHPZTS');
  if FEntry = nil then
    FEntry := BindModule(FDefinition);
  if FEntry = nil then
    raise EPhpEmbed.Create('The PHP library lacks a required symbol');
  Result := FEntry;
end;

end.
