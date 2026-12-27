/// Creates instances of registered classes. The engine layer supplies the
/// implementation, so this unit and its users do not depend on Zend.
unit PhpExt.Core.ObjectFactory;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.ClassDefinition, PhpExt.Core.PhpObjectRef;

type
  TPhpObjectFactory = function(Definition: TClassDefinition): IPhpObjectRef;

procedure UseObjectFactory(Factory: TPhpObjectFactory);
/// Property defaults apply; the constructor is not called.
function NewPhpObject(Definition: TClassDefinition): IPhpObjectRef;

implementation

uses
  PhpExt.Core.ExtensionError;

var
  GFactory: TPhpObjectFactory = nil;

procedure UseObjectFactory(Factory: TPhpObjectFactory);
begin
  GFactory := Factory;
end;

function NewPhpObject(Definition: TClassDefinition): IPhpObjectRef;
begin
  if not Assigned(GFactory) then
    raise EPhpExtension.Create('Objects can only be created inside PHP');
  Result := GFactory(Definition);
end;

end.
