program phpdemo;

{ Usage: phpdemo <path to PHP embed library> [--selftest] }

{$I ../src/PhpExt.inc}

uses
  {$IFDEF FPC}{$IFDEF UNIX}cthreads,{$ENDIF} Interfaces,{$ENDIF}
  {$IFNDEF FPC}Vcl.Forms{$ELSE}Forms{$ENDIF},
  DemoForm in 'DemoForm.pas';

var
  Form: TDemoForm;
begin
  Application.Initialize;
  Form := TDemoForm.CreateDemo(ParamStr(1));
  try
    if ParamStr(2) = '--selftest' then
    begin
      if (Pos('Hello from PHP 8', Form.Run) <> 1) or
         (Pos('Hello from PHP 8', Form.RunInBackground) <> 1) or
         (Form.ShownValue('total') <> '37.5') or
         (Form.ShownValue('colors') <> 'Array') then
        Halt(1);
    end
    else
      Form.ShowModal;
  finally
    Form.Free;
  end;
end.
