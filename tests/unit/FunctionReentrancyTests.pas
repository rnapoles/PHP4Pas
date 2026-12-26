unit FunctionReentrancyTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.Classes, System.Variants{$ELSE}Classes, Variants{$ENDIF},
  TestKit, TestArguments, PhpExt.Core.Types, PhpExt.Components.FunctionParams,
  PhpExt.Components.PhpFunctions, PhpExt.Components.PhpFunction,
  PhpExt.Components.ExtensionFunction;

type
  /// Calls itself once while its own parameters are still in use.
  TRecursor = class
    Adapter: TExtensionFunction;
    Seen: string;
    procedure Execute(Sender: TObject; Parameters: TFunctionParams;
      var ReturnValue: Variant);
  end;

procedure TRecursor.Execute(Sender: TObject; Parameters: TFunctionParams;
  var ReturnValue: Variant);
begin
  if VarToStr(Parameters[0].Value) = 'outer' then
  begin
    Adapter.Invoke(Args([TPhpValue.FromString('inner')]));
    Seen := VarToStr(Parameters[0].Value);
  end;
end;

procedure KeepsOuterArguments;
var
  Functions: TPHPFunctions;
  Target: TPHPFunction;
  Recursor: TRecursor;
begin
  Functions := TPHPFunctions.Create(nil);
  Recursor := TRecursor.Create;
  try
    Target := Functions.Add;
    Target.Parameters.Add.Name := 'text';
    Target.OnExecute := Recursor.Execute;
    Recursor.Adapter := TExtensionFunction.Create(nil, Target);
    try
      Recursor.Adapter.Invoke(Args([TPhpValue.FromString('outer')]));
    finally
      Recursor.Adapter.Free;
    end;
    CheckEquals(RawByteString('outer'), RawByteString(AnsiString(Recursor.Seen)));
    Check(VarIsEmpty(Target.Parameters[0].Value), 'declaration was modified');
  finally
    Recursor.Free;
    Functions.Free;
  end;
end;

initialization
  Test('extension function keeps its arguments across recursion', KeepsOuterArguments);

end.
