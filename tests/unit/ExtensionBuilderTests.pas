unit ExtensionBuilderTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.Classes, System.Variants{$ELSE}Classes, Variants{$ENDIF},
  TestKit, TestArguments, PhpExt.Core.Types, PhpExt.Core.ExtensionError,
  PhpExt.Core.ModuleDefinition, PhpExt.Components.PHPExtension,
  PhpExt.Components.PHPClass, PhpExt.Components.FunctionParams,
  PhpExt.Components.PhpFunction, PhpExt.Components.ExtensionBuilder;

type
  THandler = class
    procedure Double(Sender: TObject; Parameters: TFunctionParams;
      var ReturnValue: Variant);
  end;

procedure THandler.Double(Sender: TObject; Parameters: TFunctionParams;
  var ReturnValue: Variant);
begin
  ReturnValue := VarToStr(Parameters[0].Value) + VarToStr(Parameters[0].Value);
end;

procedure RegistersFunctionThatRunsItsEvent;
var
  E: TPHPExtension;
  H: THandler;
  M: TModuleDefinition;
  F: TPHPFunction;
begin
  E := TPHPExtension.Create(nil);
  H := THandler.Create;
  M := nil;
  try
    E.ModuleName := 'm';
    F := E.Functions.Add;
    F.FunctionName := 'twice';
    F.Parameters.Add.Name := 'text';
    F.OnExecute := H.Double;
    M := BuildExtensionDefinition(E);
    CheckEquals(RawByteString('abab'), M.Functions.Find('twice').Event(
      Args([TPhpValue.FromString('ab')])).Str);
  finally
    M.Free;
    H.Free;
    E.Free;
  end;
end;

procedure BuildWithoutHandler;
var
  E: TPHPExtension;
begin
  E := TPHPExtension.Create(nil);
  try
    E.ModuleName := 'm';
    E.Functions.Add.FunctionName := 'f';
    BuildExtensionDefinition(E).Free;
  finally
    E.Free;
  end;
end;

procedure RejectsFunctionWithoutHandler;
begin
  CheckRaises(BuildWithoutHandler, EPhpExtension);
end;

initialization
  Test('extension builder runs the function event', RegistersFunctionThatRunsItsEvent);
  Test('extension builder rejects a function without handler', RejectsFunctionWithoutHandler);

end.
