unit PhpExt.Zend.ZvalHolder;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Zend.Abi;

type
  IZvalHolder = interface
    ['{D4B7A1C9-3E52-4F08-9B6A-71C2E0F5A843}']
    function Source: PZval;
    /// False once the request that created the value has ended.
    function Alive: Boolean;
  end;


implementation

end.
