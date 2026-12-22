/// Composition of the sample extension: add new features here only.
unit Sample.Registration;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Registry, PhpExt.Core.Classes;

procedure RegisterSampleFunctions(Registry: TFunctionRegistry);
procedure RegisterSampleClasses(Classes: TClassRegistry);

implementation

uses
  Sample.Add, Sample.Reverse, Sample.Greet, Sample.Sum, Sample.Fibonacci,
  Sample.Counter;

procedure RegisterSampleFunctions(Registry: TFunctionRegistry);
begin
  Registry.Add('pas_add', ['a', 'b'], PasAdd);
  Registry.Add('pas_reverse', ['text'], PasReverse);
  Registry.Add('pas_greet', ['name'], PasGreet);
  Registry.Add('pas_sum', ['numbers'], PasSum);
  Registry.Add('pas_fibonacci', ['count'], PasFibonacci);
end;

procedure RegisterSampleClasses(Classes: TClassRegistry);
begin
  DefineCounter(Classes);
end;

end.
