/// Declares the sample TPHPLibrary and connects its events.
unit LibraryFactory;

{$I ../../src/PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes,{$ELSE}Classes,{$ENDIF}
  PhpExt.Components.PhpLibrary, LibraryHandlers;

/// Handlers must live as long as PHP can call the functions.
function CreateSampleLibrary(AOwner: TComponent;
  Handlers: TLibraryHandlers): TPHPLibrary;

implementation

uses
  PhpExt.Core.Signature,
  PhpExt.Components.PhpFunction, PhpExt.Components.FunctionParam;

procedure AddParameter(Target: TPHPFunction; const Name: string;
  ParamType: TPhpType);
var
  Parameter: TFunctionParam;
begin
  Parameter := Target.Parameters.Add;
  Parameter.Name := Name;
  Parameter.ParamType := ParamType;
end;

function CreateSampleLibrary(AOwner: TComponent;
  Handlers: TLibraryHandlers): TPHPLibrary;
var
  Target: TPHPFunction;
begin
  Result := TPHPLibrary.Create(AOwner);
  Result.LibraryName := 'Test';

  Target := Result.Functions.Add;
  Target.FunctionName := 'test01';
  AddParameter(Target, 'name', tpString);
  Target.OnExecute := Handlers.Greet;

  Target := Result.Functions.Add;
  Target.FunctionName := 'test02';
  AddParameter(Target, 'text', tpString);
  AddParameter(Target, 'times', tpInteger);
  Target.OnExecute := Handlers.RepeatText;
end;

end.
