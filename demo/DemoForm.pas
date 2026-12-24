/// Demo window built in code, so one source serves VCL and LCL.
unit DemoForm;

{$I ../src/PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  {$IFNDEF FPC}Vcl.Forms{$ELSE}Forms{$ENDIF},
  {$IFNDEF FPC}Vcl.Controls{$ELSE}Controls{$ENDIF},
  {$IFNDEF FPC}Vcl.StdCtrls{$ELSE}StdCtrls{$ENDIF},
  PhpExt.Embed.Errors,
  PhpExt.Components.Script;

type
  TDemoForm = class(TForm)
  private
    FScript: TPhpScript;
    FCode, FOutput: TMemo;
    procedure RunClick(Sender: TObject);
  public
    constructor CreateDemo(const LibraryPath: string);
    function Run: string;
  end;

implementation

uses
  PhpExt.Components.Engine;

constructor TDemoForm.CreateDemo(const LibraryPath: string);
var
  Engine: TPhpEngine;
  Button: TButton;

  function AddMemo(AAlign: TAlign): TMemo;
  begin
    Result := TMemo.Create(Self);
    Result.Parent := Self;
    Result.Height := 180;
    Result.Align := AAlign;
  end;

begin
  inherited CreateNew(nil);
  Caption := 'Embedded PHP';
  Width := 600;
  Height := 440;
  FCode := AddMemo(alTop);
  FCode.Text := '<?php echo "Hello from PHP ", PHP_VERSION, ", $tool";';
  Button := TButton.Create(Self);
  Button.Parent := Self;
  Button.Align := alBottom;
  Button.Caption := 'Run';
  Button.OnClick := RunClick;
  FOutput := AddMemo(alClient);
  FOutput.ReadOnly := True;

  Engine := TPhpEngine.Create(Self);
  Engine.LibraryPath := LibraryPath;
  Engine.Active := True;
  FScript := TPhpScript.Create(Self);
  FScript.Engine := Engine;
  FScript.Variables.Add({$IFDEF FPC}'tool=Lazarus'{$ELSE}'tool=Delphi'{$ENDIF});
end;

function TDemoForm.Run: string;
var
  Error: TPhpError;
begin
  FScript.Code.Assign(FCode.Lines);
  FScript.Execute;
  Result := FScript.Output;
  FOutput.Text := Result;
  for Error in FScript.Errors do
    FOutput.Lines.Add(FormatPhpError(Error));
end;

procedure TDemoForm.RunClick(Sender: TObject);
begin
  Run;
end;

end.
