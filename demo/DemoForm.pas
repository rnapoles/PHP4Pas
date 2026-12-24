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
    FButton: TButton;
    procedure ShowResult(Sender: TObject);
    procedure RunClick(Sender: TObject);
  public
    constructor CreateDemo(const LibraryPath: string);
    function Run: string;
    /// Waits for a background run; used by the self test.
    function RunInBackground: string;
  end;

implementation

uses
  PhpExt.Components.Engine;

constructor TDemoForm.CreateDemo(const LibraryPath: string);
var
  Engine: TPhpEngine;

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
  FButton := TButton.Create(Self);
  FButton.Parent := Self;
  FButton.Align := alBottom;
  FButton.Caption := 'Run';
  FButton.OnClick := RunClick;
  FOutput := AddMemo(alClient);
  FOutput.ReadOnly := True;

  Engine := TPhpEngine.Create(Self);
  Engine.LibraryPath := LibraryPath;
  Engine.Threaded := True;
  Engine.Active := True;
  FScript := TPhpScript.Create(Self);
  FScript.Engine := Engine;
  FScript.OnExecuted := ShowResult;
  FScript.Variables.AddRawString({$IFDEF FPC}'tool=Lazarus'{$ELSE}'tool=Delphi'{$ENDIF});
end;

procedure TDemoForm.ShowResult(Sender: TObject);
var
  Error: TPhpError;
begin
  FOutput.Text := FScript.Output;
  for Error in FScript.Errors do
    FOutput.Lines.Add(FormatPhpError(Error));
  FButton.Enabled := True;
end;

function TDemoForm.Run: string;
begin
  FScript.Code.Assign(FCode.Lines);
  FScript.Execute;
  Result := FScript.Output;
end;

function TDemoForm.RunInBackground: string;
begin
  RunClick(nil);
  while FScript.Running do
    CheckSynchronize(10);
  Result := FScript.Output;
end;

procedure TDemoForm.RunClick(Sender: TObject);
begin
  FScript.Code.Assign(FCode.Lines);
  FButton.Enabled := False;
  try
    FScript.ExecuteAsync; { the window stays responsive }
  except
    FButton.Enabled := True;
    raise;
  end;
end;

end.
