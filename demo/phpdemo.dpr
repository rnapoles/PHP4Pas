program phpdemo;

{ Usage: phpdemo <path to PHP embed library> [--selftest [--objects]]
  --objects fails the self test when the build lacks the object sample. }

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
{$IFNDEF PHPHOSTFUNCTIONS}
      if ParamStr(3) = '--objects' then
        Halt(2); { the PHP8x define did not reach the compiler }
{$ENDIF}
      if (Pos('Hello from PHP 8', Form.Run) <> 1) or
         (Pos('Hello from PHP 8', Form.RunInBackground) <> 1) or
         (Form.ShownValue('total') <> '37.5') or
         (Form.ShownValue('colors') <> 'Array')
{$IFDEF PHPHOSTFUNCTIONS}
         or not Form.ObjectsChanged
{$ENDIF} then
        Halt(1);
    end
    else
      Form.ShowModal;
  finally
    Form.Free;
  end;
end.
