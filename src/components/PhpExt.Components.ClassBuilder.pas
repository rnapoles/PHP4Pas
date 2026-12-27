/// Adds a TPHPClass to a module definition.
unit PhpExt.Components.ClassBuilder;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.ModuleDefinition, PhpExt.Components.PHPExtension,
  PhpExt.Components.PHPClass;

/// Bases must already be in the definition. Extension owns the method adapters.
procedure BuildClass(Extension: TPHPExtension; Source: TPHPClass;
  Definition: TModuleDefinition);

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.Signature, PhpExt.Core.Members, PhpExt.Core.ExtensionError,
  PhpExt.Core.ClassDefinition, PhpExt.Components.PHPClassMethod,
  PhpExt.Components.ClassProperty, PhpExt.Components.DeclaredReturn, PhpExt.Components.ParamSignature,
  PhpExt.Components.ExtensionMethod, PhpExt.Components.ExtensionStaticMethod,
  PhpExt.Components.DeclaredProperties;

procedure RequireHandler(Assigned_: Boolean; Owner: TPHPClass;
  Method: TPHPClassMethod);
begin
  if not Assigned_ then
    raise EPhpExtension.CreateFmt('Method %s::%s has no handler',
      [Owner.PHPClassName, Method.Name]);
end;

procedure AddStatic(Extension: TPHPExtension; Owner: TPHPClass;
  Source: TPHPClassMethod; Target: TClassDefinition);
var
  Adapter: TExtensionStaticMethod;
begin
  RequireHandler(Assigned(Source.OnExecuteStatic), Owner, Source);
  Adapter := TExtensionStaticMethod.Create(Extension, Source,
    DeclaredProperties(Extension, Owner, True));
  Target.AddStaticEventMethod(UTF8Encode(Source.Name),
    ParamsSignature(Source.Parameters, Source.StrictTypes),
    DeclaredReturn(Source), Adapter.Invoke, DeclaredReturnNullable(Source));
  Target.FindMethod(UTF8Encode(Source.Name)).Signature.TypeErrors := Source.StrictTypes;
end;

procedure AddInstance(Extension: TPHPExtension; Owner: TPHPClass;
  Source: TPHPClassMethod; Target: TClassDefinition);
var
  Adapter: TExtensionMethod;
  Returns: TPhpType;
  Nullable: Boolean;
begin
  RequireHandler(Assigned(Source.OnExecute), Owner, Source);
  Returns := ptNone;
  Nullable := False;
  if not SameText(Source.Name, '__construct') then
  begin
    Returns := DeclaredReturn(Source);
    Nullable := DeclaredReturnNullable(Source);
  end;
  Adapter := TExtensionMethod.Create(Extension, Source,
    DeclaredProperties(Extension, Owner, False), Owner.NativeObject);
  Target.AddEventMethod(UTF8Encode(Source.Name),
    ParamsSignature(Source.Parameters, Source.StrictTypes), Returns,
    Adapter.Invoke, Nullable);
  Target.FindMethod(UTF8Encode(Source.Name)).Signature.TypeErrors := Source.StrictTypes;
end;

procedure AddBases(Source: TPHPClass; Definition: TModuleDefinition;
  Target: TClassDefinition);
var
  I: Integer;
begin
  if Source.BuiltInParent <> bpNone then
    Target.ExtendsBuiltIn(Source.BuiltInParent);
  if Source.ParentClass <> '' then
    Target.Extends(Definition.Classes.Find(UTF8Encode(Source.ParentClass)));
  for I := 0 to Source.ImplementsInterfaces.Count - 1 do
    Target.AddInterface(
      Definition.Classes.Find(UTF8Encode(Source.ImplementsInterfaces[I])));
end;

procedure BuildClass(Extension: TPHPExtension; Source: TPHPClass;
  Definition: TModuleDefinition);
var
  I: Integer;
  Target: TClassDefinition;
  Item: TClassProperty;
begin
  Target := Definition.Classes.Add(UTF8Encode(Source.PHPClassName));
  Source.BindDefinition(Target);
  if Source.NativeObject then
    Target.EnableNative;
  AddBases(Source, Definition, Target);
  for I := 0 to Source.Constants.Count - 1 do
    Target.AddConstant(UTF8Encode(Source.Constants[I].Name),
      Source.Constants[I].ConstantValue);
  for I := 0 to Source.Properties.Count - 1 do
  begin
    Item := Source.Properties[I];
    Target.AddTypedProperty(UTF8Encode(Item.Name), Item.PropertyType,
      Item.DefaultValue, Item.Visibility, False, Item.IsStatic);
  end;
  for I := 0 to Source.Methods.Count - 1 do
    if Source.Methods[I].IsStatic then
      AddStatic(Extension, Source, Source.Methods[I], Target)
    else
      AddInstance(Extension, Source, Source.Methods[I], Target);
end;

end.
