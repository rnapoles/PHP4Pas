/// Demo window built in code, so one source serves VCL and LCL.
unit DemoForm;

{$I ../src/PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  {$IFNDEF FPC}Vcl.Forms{$ELSE}Forms{$ENDIF},
  {$IFNDEF FPC}Vcl.Controls{$ELSE}Controls{$ENDIF},
  {$IFNDEF FPC}Vcl.StdCtrls{$ELSE}StdCtrls{$ENDIF},
  {$IFNDEF FPC}Vcl.Grids{$ELSE}Grids{$ENDIF},
  {$IFNDEF FPC}Vcl.ValEdit{$ELSE}ValEdit{$ENDIF},
  PhpExt.Embed.Errors,
  PhpExt.Components.Script;

type
  TDemoForm = class(TForm)
  private
    FScript: TPhpScript;
    FCode, FOutput: TMemo;
    FButton: TButton;
    FVariableList: TValueListEditor;
    procedure CreateVariableList;
    procedure DefineVariables;
    procedure ShowVariables;
    procedure ShowResult(Sender: TObject);
    procedure RunClick(Sender: TObject);
  public
    constructor CreateDemo(const LibraryPath: string);
    function Run: string;
    /// Waits for a background run; used by the self test.
    function RunInBackground: string;
    /// The value shown in the list; used by the self test.
    function ShownValue(const Name: string): string;
  end;

implementation

uses
  PhpExt.Components.Engine;

const
  SampleCode =
    '<?php' + sLineBreak +
    '$total = $quantity * $price;' + sLineBreak +
    '$gross = round($total * (1 + $taxRate), 2);' + sLineBreak +
    '$available = $inStock && $quantity > 0;' + sLineBreak +
    '$summary = "$quantity x $product = $gross";' + sLineBreak +
    '$colors = ["red", "green"];' + sLineBreak +
    '$phpVersion = PHP_VERSION;' + sLineBreak +
    'echo "Hello from PHP ", PHP_VERSION, ", $tool", PHP_EOL, $summary;';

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
  Height := 660;
  FCode := AddMemo(alTop);
  FCode.Text := SampleCode;
  FButton := TButton.Create(Self);
  FButton.Parent := Self;
  FButton.Align := alBottom;
  FButton.Caption := 'Run';
  FButton.OnClick := RunClick;
  FOutput := AddMemo(alTop);
  FOutput.Top := FCode.Height; { below the code }
  FOutput.Height := 100;
  FOutput.ReadOnly := True;
  CreateVariableList;

  Engine := TPhpEngine.Create(Self);
  Engine.LibraryPath := LibraryPath;
  //Engine.Backend:= pbProcess;
  Engine.Threaded := True;
  Engine.Active := True;

  FScript := TPhpScript.Create(Self);
  FScript.Engine := Engine;
  FScript.OnExecuted := ShowResult;
  DefineVariables;
end;

procedure TDemoForm.CreateVariableList;
begin
  FVariableList := TValueListEditor.Create(Self);
  FVariableList.Parent := Self;
  FVariableList.Align := alClient;
  FVariableList.Options := FVariableList.Options - [goEditing, goAlwaysShowEditor];
  FVariableList.TitleCaptions.Clear;
  FVariableList.TitleCaptions.Add('Variable');
  FVariableList.TitleCaptions.Add('Value');
end;

procedure TDemoForm.DefineVariables;
begin
  FScript.AddVariable('tool', {$IFDEF FPC}'Lazarus'{$ELSE}'Delphi'{$ENDIF});
  FScript.AddVariable('product', 'Notebook');
  FScript.AddVariable('quantity', 3);
  FScript.AddVariable('price', 12.5);
  FScript.AddVariable('taxRate', 0.16);
  FScript.AddVariable('inStock', True);
end;

procedure TDemoForm.ShowVariables;
begin
  FVariableList.Strings.BeginUpdate;
  try
    FVariableList.Strings.Clear;
    FScript.ListVariables(FVariableList.Strings);
  finally
    FVariableList.Strings.EndUpdate;
  end;
end;

function TDemoForm.ShownValue(const Name: string): string;
begin
  Result := FVariableList.Strings.Values[Name];
end;

procedure TDemoForm.ShowResult(Sender: TObject);
var
  Error: TPhpError;
begin
  FOutput.Text := FScript.Output;
  for Error in FScript.Errors do
    FOutput.Lines.Add(FormatPhpError(Error));
  ShowVariables;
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
