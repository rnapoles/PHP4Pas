/// Translates a TPHPExtension its classes and interfaces into a core module definition.
unit PhpExt.Components.ExtensionBuilder;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.ModuleDefinition, PhpExt.Components.PHPExtension;

/// The caller owns the result. Extension must outlive it and must not change.
function BuildExtensionDefinition(Extension: TPHPExtension): TModuleDefinition;

implementation

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Core.Signature, PhpExt.Core.ExtensionError,
  PhpExt.Components.PhpFunction, PhpExt.Components.PHPClass,
  PhpExt.Components.PHPInterface, PhpExt.Components.DeclaredReturn, PhpExt.Components.ParamSignature,
  PhpExt.Components.ExtensionFunction, PhpExt.Components.ExtensionLifecycle,
  PhpExt.Components.ExtensionInfo, PhpExt.Components.TypeOrder,
  PhpExt.Components.ClassBuilder, PhpExt.Components.InterfaceBuilder;

procedure AddFunctions(Extension: TPHPExtension; Definition: TModuleDefinition);
var
  I: Integer;
  Source: TPHPFunction;
  Adapter: TExtensionFunction;
begin
  for I := 0 to Extension.Functions.Count - 1 do
  begin
    Source := Extension.Functions[I];
    if not Assigned(Source.OnExecute) then
      raise EPhpExtension.CreateFmt('Function %s has no OnExecute', [Source.FunctionName]);
    Adapter := TExtensionFunction.Create(Extension, Source);
    Definition.Functions.AddEvent(UTF8Encode(Source.FunctionName),
      ParamsSignature(Source.Parameters, Source.StrictTypes),
      DeclaredReturn(Source), Adapter.Invoke, DeclaredReturnNullable(Source));
    Definition.Functions.Find(UTF8Encode(Source.FunctionName))
      .Signature.TypeErrors := Source.StrictTypes;
  end;
end;

procedure AddSettings(Extension: TPHPExtension; Definition: TModuleDefinition);
var
  I: Integer;
begin
  for I := 0 to Extension.Constants.Count - 1 do
    Definition.Constants.Add(UTF8Encode(Extension.Constants[I].Name),
      Extension.Constants[I].ConstantValue);
  for I := 0 to Extension.IniEntries.Count - 1 do
    Definition.Settings.Add(UTF8Encode(Extension.IniEntries[I].Name),
      UTF8Encode(Extension.IniEntries[I].DefaultValue),
      Extension.IniEntries[I].Access);
end;

procedure AddTypes(Extension: TPHPExtension; Definition: TModuleDefinition);
var
  I: Integer;
  Types: TList;
begin
  Types := OrderedTypes(Extension);
  try
    for I := 0 to Types.Count - 1 do
      if TComponent(Types[I]) is TPHPClass then
        BuildClass(Extension, TPHPClass(Types[I]), Definition)
      else
        BuildInterface(TPHPInterface(Types[I]), Definition);
  finally
    Types.Free;
  end;
end;

function BuildExtensionDefinition(Extension: TPHPExtension): TModuleDefinition;
begin
  Result := TModuleDefinition.Create(AnsiString(Extension.ModuleName),
    AnsiString(Extension.Version));
  try
    AddFunctions(Extension, Result);
    AddSettings(Extension, Result);
    AddTypes(Extension, Result);
    Result.Lifecycle := TExtensionLifecycle.Create(Extension);
    Result.Info := TExtensionInfo.Create(Extension);
  except
    Result.Free;
    raise;
  end;
end;

end.
