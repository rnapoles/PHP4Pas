unit FunctionParamAssignTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Core.Signature, PhpExt.Components.PhpFunctions,
  PhpExt.Components.PhpFunction;

procedure CopiesParameterDeclarations;
var
  Source, Target: TPHPFunctions;
  Item: TPHPFunction;
begin
  Source := TPHPFunctions.Create(nil);
  Target := TPHPFunctions.Create(nil);
  try
    Item := Source.Add;
    with Item.Parameters.Add do
    begin
      Name := 'n';
      ParamType := ptInt;
    end;
    Target.Add.Parameters := Item.Parameters;
    CheckEquals(RawByteString('n'), RawByteString(AnsiString(Target[0].Parameters[0].Name)));
    Check(Target[0].Parameters[0].ParamType = ptInt, 'type lost');
  finally
    Target.Free;
    Source.Free;
  end;
end;

initialization
  Test('parameter collections can be assigned', CopiesParameterDeclarations);

end.
