/// Composition of the sample extension: add new features here only.
unit Sample.Registration;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.ModuleDefinition,
  PhpExt.Core.Registry, PhpExt.Core.ClassRegistry;

procedure RegisterSampleFunctions(Registry: TFunctionRegistry);
procedure RegisterSampleClasses(Classes: TClassRegistry);

/// Composes the whole sample module.
procedure RegisterSampleModule(Definition: TModuleDefinition);

implementation

uses
  Sample.Lifecycle, Sample.Info, Sample.Configuration,
  PhpExt.Core.Types, PhpExt.Core.Signature,
  Sample.Average, Sample.Describe, Sample.Swap,
  Sample.Add, Sample.Reverse, Sample.Greet, Sample.Sum, Sample.Fibonacci,
  Sample.Counter, Sample.ShapeInterface, Sample.ShapeException,
  Sample.DimensionException, Sample.Rectangle, Sample.Square, Sample.FileClass, Sample.SocketClass, Sample.Events, Sample.Map;

procedure RegisterSampleFunctions(Registry: TFunctionRegistry);
begin
  Registry.Add('pas_add', [Param('a', ptInt), Param('b', ptInt)], ptInt, PasAdd);
  Registry.Add('pas_reverse', [Param('text', ptString)], ptString, PasReverse);
  Registry.Add('pas_greet',
    [Param('name', ptString).WithDefault(TPhpValue.Null),
     Param('shout', ptBool).WithDefault(TPhpValue.FromBool(False))],
    ptString, PasGreet);
  Registry.Add('pas_sum', [Param('numbers', ptArray)], ptInt, PasSum);
  Registry.Add('pas_fibonacci', [Param('count', ptInt)], ptArray, PasFibonacci);
  Registry.Add('pas_average', [Param('numbers', ptArray)], ptFloat, PasAverage, True);
  Registry.Add('pas_scale',
    [Param('value', ptFloat),
     Param('factor', ptFloat).WithDefault(TPhpValue.FromFloat(2))],
    ptFloat, PasScale);
  Registry.Add('pas_describe', [Param('data', ptArray)], ptArray, PasDescribe);
  Registry.Add('pas_swap',
    [Param('a', ptMixed).AsByRef, Param('b', ptMixed).AsByRef], ptVoid, PasSwap);
  Registry.Add('pas_map',
    [Param('items', ptArray), Param('callback', ptCallable)], ptArray, PasMap);
end;

procedure RegisterSampleClasses(Classes: TClassRegistry);
begin
  DefineCounter(Classes);
  DefineFile(Classes);
  DefineSocket(Classes);
  DefineEvents(Classes);
  { parents and interfaces first }
  DefineShapeInterface(Classes);
  DefineShapeException(Classes);
  DefineDimensionException(Classes);
  DefineRectangle(Classes);
  DefineSquare(Classes);
end;

procedure RegisterSampleModule(Definition: TModuleDefinition);
begin
  RegisterSampleFunctions(Definition.Functions);
  RegisterSampleClasses(Definition.Classes);
  DefineSampleConstants(Definition.Constants);
  DefineSampleSettings(Definition.Settings);
  Definition.Lifecycle := TSampleLifecycle.Create;
  Definition.Info := TSampleInfo.Create;
end;

end.
