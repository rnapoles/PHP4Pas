unit MethodReentrancyTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.Classes, System.Variants{$ELSE}Classes, Variants{$ENDIF},
  TestKit, TestArguments, PhpExt.Core.Types, PhpExt.Components.FunctionParams,
  PhpExt.Components.PHPClassMethods, PhpExt.Components.PHPClassMethod,
  PhpExt.Components.PHPClassInstance, PhpExt.Components.ExtensionMethod;

type
  /// Calls itself once while its own parameters are still in use.
  TRecursor = class
    Adapter: TExtensionMethod;
    Seen: string;
    procedure Execute(Sender: TObject; Instance: TPHPClassInstance;
      Parameters: TFunctionParams;
      var ReturnValue: Variant);
  end;

procedure TRecursor.Execute(Sender: TObject; Instance: TPHPClassInstance;
      Parameters: TFunctionParams;
  var ReturnValue: Variant);
begin
  if VarToStr(Parameters[0].Value) = 'outer' then
  begin
    Adapter.Invoke(nil, Args([TPhpValue.FromString('inner')]));
    Seen := VarToStr(Parameters[0].Value);
  end;
end;

procedure KeepsOuterArguments;
var
  Methods: TPHPClassMethods;
  Target: TPHPClassMethod;
  Recursor: TRecursor;
begin
  Methods := TPHPClassMethods.Create(nil);
  Recursor := TRecursor.Create;
  try
    Target := Methods.Add;
    Target.Parameters.Add.Name := 'text';
    Target.OnExecute := Recursor.Execute;
    { the handler never touches the object, so none is needed }
    Recursor.Adapter := TExtensionMethod.Create(nil, Target, nil);
    try
      Recursor.Adapter.Invoke(nil, Args([TPhpValue.FromString('outer')]));
    finally
      Recursor.Adapter.Free;
    end;
    CheckEquals(RawByteString('outer'), RawByteString(AnsiString(Recursor.Seen)));
  finally
    Recursor.Free;
    Methods.Free;
  end;
end;

initialization
  Test('class method keeps its arguments across recursion', KeepsOuterArguments);

end.
