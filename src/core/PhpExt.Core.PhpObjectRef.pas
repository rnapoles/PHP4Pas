/// A PHP object created from Pascal. Holds one reference to it.
/// Valid only during the current request; never keep it in a field.
unit PhpExt.Core.PhpObjectRef;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Types, PhpExt.Core.PhpObject;

type
  IPhpObjectRef = interface
    ['{7E1A4B90-2C6D-4F35-8A9B-D3C05E71F248}']
    /// Valid while this reference is alive.
    function Properties: IPhpObject;
  end;

function ObjectValue(const Value: IPhpObjectRef): TPhpValue;

implementation

function ObjectValue(const Value: IPhpObjectRef): TPhpValue;
begin
  Result := TPhpValue.FromReference(pvObject, Value);
end;

end.
