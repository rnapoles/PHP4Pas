/// Translates a TPHPExtension and its TPHPClasses into a core module definition.
unit PhpExt.Components.ExtensionBuilder;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.ModuleDefinition, PhpExt.Components.PHPExtension;

/// The caller owns the result. Extension must outlive it and must not change.
function BuildExtensionDefinition(Extension: TPHPExtension): TModuleDefinition;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.Signature, PhpExt.Core.ExtensionError, PhpExt.Core.ClassDefinition,
  PhpExt.Components.PhpFunction, PhpExt.Components.PHPClass,
  PhpExt.Components.PHPClassMethod, PhpExt.Components.ClassProperty,
  PhpExt.Components.ParamSignature, PhpExt.Components.ExtensionFunction,
  PhpExt.Components.ExtensionMethod, PhpExt.Components.ExtensionLifecycle,
  PhpExt.Components.ExtensionInfo;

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
      ParamsSignature(Source.Parameters), ptMixed, Adapter.Invoke);
  end;
end;

procedure AddMethod(Extension: TPHPExtension; Owner: TPHPClass;
  Source: TPHPClassMethod; Target: TClassDefinition);
var
  Adapter: TExtensionMethod;
  Returns: TPhpType;
begin
  if not Assigned(Source.OnExecute) then
    raise EPhpExtension.CreateFmt('Method %s::%s has no OnExecute',
      [Owner.PHPClassName, Source.Name]);
  Returns := ptMixed;
  if SameText(Source.Name, '__construct') then
    Returns := ptNone;
  Adapter := TExtensionMethod.Create(Extension, Source, Owner.Properties);
  Target.AddEventMethod(UTF8Encode(Source.Name), ParamsSignature(Source.Parameters),
    Returns, Adapter.Invoke);
end;

procedure AddClass(Extension: TPHPExtension; Source: TPHPClass;
  Definition: TModuleDefinition);
var
  I: Integer;
  Target: TClassDefinition;
  Item: TClassProperty;
begin
  Target := Definition.Classes.Add(UTF8Encode(Source.PHPClassName));
  for I := 0 to Source.Properties.Count - 1 do
  begin
    Item := Source.Properties[I];
    Target.AddTypedProperty(UTF8Encode(Item.Name), Item.PropertyType,
      Item.DefaultValue, Item.Visibility);
  end;
  for I := 0 to Source.Methods.Count - 1 do
    AddMethod(Extension, Source, Source.Methods[I], Target);
end;

function BuildExtensionDefinition(Extension: TPHPExtension): TModuleDefinition;
var
  I: Integer;
begin
  Result := TModuleDefinition.Create(AnsiString(Extension.ModuleName),
    AnsiString(Extension.Version));
  try
    AddFunctions(Extension, Result);
    for I := 0 to Extension.ClassCount - 1 do
      AddClass(Extension, TPHPClass(Extension.Classes[I]), Result);
    Result.Lifecycle := TExtensionLifecycle.Create(Extension);
    Result.Info := TExtensionInfo.Create(Extension);
  except
    Result.Free;
    raise;
  end;
end;

end.
