/// The PHP object a method was called on. Valid during that call only.
unit PhpExt.Components.PHPClassInstance;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.PhpObject, PhpExt.Components.PHPPropertyValues;

type
  TPHPClassInstance = class(TPHPPropertyValues)
  private
    FObject: IPhpObject;
  public
    constructor Create(const AObject: IPhpObject;
      const ADeclared: TClassPropertyArray);
    property PhpObject: IPhpObject read FObject;
  end;

implementation

constructor TPHPClassInstance.Create(const AObject: IPhpObject;
  const ADeclared: TClassPropertyArray);
begin
  inherited Create(AObject, ADeclared);
  FObject := AObject;
end;

end.
