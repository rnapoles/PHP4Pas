unit LibraryReentrancyTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.Classes, System.Variants{$ELSE}Classes, Variants{$ENDIF},
  TestKit, TestArguments, PhpExt.Core.Types, PhpExt.Components.FunctionParams,
  PhpExt.Components.PhpLibrary, PhpExt.Components.PhpFunction,
  PhpExt.Components.FunctionProxy;

{$IFDEF PHPHOSTFUNCTIONS}
type
  /// Calls itself once while its own parameters are still in use.
  TRecursor = class
    Adapter: TFunctionProxy;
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
  Source: TPHPLibrary;
  Target: TPHPFunction;
  Recursor: TRecursor;
begin
  Source := TPHPLibrary.Create(nil);
  Recursor := TRecursor.Create;
  try
    Target := Source.Functions.Add;
    Target.Parameters.Add.Name := 'text';
    Target.OnExecute := Recursor.Execute;
    Recursor.Adapter := TFunctionProxy.Create(nil, Source, Target);
    try
      Recursor.Adapter.Invoke(Args([TPhpValue.FromString('outer')]));
    finally
      Recursor.Adapter.Free;
    end;
    CheckEquals(RawByteString('outer'), RawByteString(AnsiString(Recursor.Seen)));
  finally
    Recursor.Free;
    Source.Free;
  end;
end;
{$ENDIF}

initialization
{$IFDEF PHPHOSTFUNCTIONS}
  Test('library function keeps its arguments across recursion', KeepsOuterArguments);
{$ENDIF}

end.
