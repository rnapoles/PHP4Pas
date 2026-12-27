program run_unit_tests;

{$I ../../src/PhpExt.inc}
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}

uses
  {$IFDEF FPC}{$IFDEF UNIX}cthreads,{$ENDIF}{$ENDIF}
  TestKit,
  VariantValueSafetyTests in 'VariantValueSafetyTests.pas',
  ProduceInstanceTests in 'ProduceInstanceTests.pas',
  CollectionParamTests in 'CollectionParamTests.pas',
  VariantArrayTests in 'VariantArrayTests.pas',
  StrictTypesTests in 'StrictTypesTests.pas',
  ModuleSettingsBuildTests in 'ModuleSettingsBuildTests.pas',
  InheritanceBuildTests in 'InheritanceBuildTests.pas',
  OptionalArgumentBindingTests in 'OptionalArgumentBindingTests.pas',
  OptionalParamSignatureTests in 'OptionalParamSignatureTests.pas',
  FunctionParamAssignTests in 'FunctionParamAssignTests.pas',
  LibraryReentrancyTests in 'LibraryReentrancyTests.pas',
  MethodReentrancyTests in 'MethodReentrancyTests.pas',
  FunctionReentrancyTests in 'FunctionReentrancyTests.pas',
  PhpClassComponentTests in 'PhpClassComponentTests.pas',
  ExtensionBuilderTests in 'ExtensionBuilderTests.pas',
  BackgroundRunTests in 'BackgroundRunTests.pas',
  LineFileTests in 'LineFileTests.pas',
  MapFeatureTests in 'MapFeatureTests.pas',
  CallableSignatureTests in 'CallableSignatureTests.pas',
  ErrorReportTests in 'ErrorReportTests.pas',
  LimitSettingsTests in 'LimitSettingsTests.pas',
  QuantityTests in 'QuantityTests.pas',
  IniRegistryTests in 'IniRegistryTests.pas',
  ConstantRegistryTests in 'ConstantRegistryTests.pas',
  EvalSourceTests in 'EvalSourceTests.pas',
  ArgumentQuotingTests in 'ArgumentQuotingTests.pas',
  BackendSelectionTests in 'BackendSelectionTests.pas',
  ArrayKeyTests in 'ArrayKeyTests.pas',
  SignatureTests in 'SignatureTests.pas',
  ArgumentBindingTests in 'ArgumentBindingTests.pas',
  ValueLimitTests in 'ValueLimitTests.pas',
  AverageFeatureTests in 'AverageFeatureTests.pas',
  SwapFeatureTests in 'SwapFeatureTests.pas',
  ClassInterfaceTests in 'ClassInterfaceTests.pas',
  ClassInheritanceTests in 'ClassInheritanceTests.pas',
  ClassPropertyTests in 'ClassPropertyTests.pas',
  ClassConstantTests in 'ClassConstantTests.pas',
  ClassRegistryTests in 'ClassRegistryTests.pas',
  ScriptBootstrapTests in 'ScriptBootstrapTests.pas',
  ScriptComponentTests in 'ScriptComponentTests.pas',
  SafeMathAddTests in 'SafeMathAddTests.pas',
  SafeMathSizeTests in 'SafeMathSizeTests.pas',
  DynamicArrayTests in 'DynamicArrayTests.pas',
  RegistryTests in 'RegistryTests.pas',
  EventRegistrationTests in 'EventRegistrationTests.pas',
  ModuleDefinitionTests in 'ModuleDefinitionTests.pas',
  AddFeatureTests in 'AddFeatureTests.pas',
  ReverseFeatureTests in 'ReverseFeatureTests.pas',
  GreetFeatureTests in 'GreetFeatureTests.pas',
  SumFeatureTests in 'SumFeatureTests.pas',
  FibonacciFeatureTests in 'FibonacciFeatureTests.pas',
  ModuleEntryTests in 'ModuleEntryTests.pas',
  MarshalTests in 'MarshalTests.pas';

begin
  if RunTests <> 0 then
    Halt(1);
end.
