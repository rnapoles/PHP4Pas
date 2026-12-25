/// Click, Show, Hide and SetFocus for visual controls. Add this unit to a uses
/// clause of the application; it needs the LCL or VCL.
unit PhpExt.Components.ControlMethods;

{$I ../PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.Classes, Vcl.Controls, Vcl.StdCtrls,
  {$ELSE}Classes, Controls, StdCtrls,{$ENDIF}
  PhpExt.Core.Types, PhpExt.Components.ObjectMethods;

function Click(Instance: TPersistent; const Args: array of TPhpValue): TPhpValue;
begin
  {$IFDEF FPC}TCustomButton{$ELSE}TButton{$ENDIF}(Instance).Click;
  Result := TPhpValue.Null;
end;

function Show(Instance: TPersistent; const Args: array of TPhpValue): TPhpValue;
begin
  TControl(Instance).Show;
  Result := TPhpValue.Null;
end;

function Hide(Instance: TPersistent; const Args: array of TPhpValue): TPhpValue;
begin
  TControl(Instance).Hide;
  Result := TPhpValue.Null;
end;

function SetFocus(Instance: TPersistent; const Args: array of TPhpValue): TPhpValue;
begin
  TWinControl(Instance).SetFocus;
  Result := TPhpValue.Null;
end;

initialization
  RegisterPhpMethod({$IFDEF FPC}TCustomButton{$ELSE}TButton{$ENDIF}, 'Click', Click);
  RegisterPhpMethod(TControl, 'Show', Show);
  RegisterPhpMethod(TControl, 'Hide', Hide);
  RegisterPhpMethod(TWinControl, 'SetFocus', SetFocus);

end.
