library pas_sample;

{$I ../src/PhpExt.inc}

uses
  {$IFDEF UNIX}{$IFDEF PHPZTS}cthreads,{$ENDIF}{$ENDIF}
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.SafeMath in '../src/core/PhpExt.Core.SafeMath.pas',
  PhpExt.Core.DynamicArray in '../src/core/PhpExt.Core.DynamicArray.pas',
  PhpExt.Core.Types in '../src/core/PhpExt.Core.Types.pas',
  PhpExt.Core.Registry in '../src/core/PhpExt.Core.Registry.pas',
  PhpExt.Zend.Abi in '../src/zend/PhpExt.Zend.Abi.pas',
  PhpExt.Zend.Api in '../src/zend/PhpExt.Zend.Api.pas',
  PhpExt.Zend.Marshal in '../src/zend/PhpExt.Zend.Marshal.pas',
  PhpExt.Zend.Dispatch in '../src/zend/PhpExt.Zend.Dispatch.pas',
  PhpExt.Zend.Module in '../src/zend/PhpExt.Zend.Module.pas',
  Sample.Add in 'Sample.Add.pas',
  Sample.Reverse in 'Sample.Reverse.pas',
  Sample.Greet in 'Sample.Greet.pas',
  Sample.Sum in 'Sample.Sum.pas',
  Sample.Fibonacci in 'Sample.Fibonacci.pas',
  Sample.Registration in 'Sample.Registration.pas';

var
  GModule: TPhpModule = nil;
  { PHP dereferences the result of get_module without a nil check. An entry with
    API number 0 makes it report an incompatible module instead of crashing. }
  GRejected: TZendModuleEntry;

function get_module: PZendModuleEntry; cdecl;
var
  Api: TZendApi;
  Registry: TFunctionRegistry;
begin
  FillChar(GRejected, SizeOf(GRejected), 0);
  GRejected.Size := SizeOf(GRejected);
  GRejected.Name := 'pas_sample';
  Result := @GRejected;
  try
    if GModule = nil then
    begin
      if not LoadZendApi(Api) then
        Exit;
      Registry := TFunctionRegistry.Create;
      try
        RegisterSampleFunctions(Registry);
        GModule := TPhpModule.Create('pas_sample', '1.0.0', Registry, PhpDispatch);
      except
        Registry.Free;
        raise;
      end;
      ConfigureDispatcher(Api, GModule.Registry);
    end;
    Result := GModule.Entry;
  except
    Result := @GRejected;
  end;
end;

exports
  get_module;

begin
end.
