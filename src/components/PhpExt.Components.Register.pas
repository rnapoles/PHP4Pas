/// Design-time registration for the Delphi and Lazarus IDEs.
unit PhpExt.Components.Register;

{$I ../PhpExt.inc}

interface

procedure Register;

implementation

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.Engine, PhpExt.Components.Script,
  PhpExt.Components.WebScript, PhpExt.Components.PhpLibrary,
  PhpExt.Components.PHPExtension, PhpExt.Components.PHPClass,
  PhpExt.Components.PHPInterface;

procedure Register;
begin
  RegisterComponents('PHP', [TPhpEngine, TPhpScript, TPhpWebScript, TPHPLibrary,
    TPHPExtension, TPHPClass,
    TPHPInterface]);
end;

end.
