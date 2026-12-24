/// Rejects declarations that PHP would refuse with a fatal error at startup.
unit PhpExt.Core.ClassValidator;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.ClassRegistry;


/// Raises EPhpExtension on the first problem.
procedure ValidateClasses(Classes: TClassRegistry);

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.ExtensionError, PhpExt.Core.Signature, PhpExt.Core.Members,
  PhpExt.Core.ClassDefinition, PhpExt.Core.MethodDefinition;

procedure Fail(Definition: TClassDefinition; const Reason: string);
begin
  raise EPhpExtension.CreateFmt('Class %s: %s', [string(Definition.Name), Reason]);
end;

{ Deliberately stricter than PHP: identical types, no variance. }
function SameShape(A, B: TPhpSignature): Boolean;
var
  I: Integer;
begin
  Result := (A.Count = B.Count) and (A.Required <= B.Required) and
    (A.Returns = B.Returns) and (A.ReturnNullable = B.ReturnNullable);
  if Result then
    for I := 0 to A.Count - 1 do
      Result := Result and (A[I].Kind = B[I].Kind) and
        (A[I].Nullable = B[I].Nullable) and (A[I].ByRef = B[I].ByRef);
end;

function FindImplementation(Definition: TClassDefinition;
  const Name: RawByteString): TMethodDefinition;
begin
  Result := nil;
  while (Result = nil) and (Definition <> nil) do
  begin
    Result := Definition.FindMethod(Name);
    Definition := Definition.Parent;
  end;
end;

procedure CheckContract(Target, Contract: TClassDefinition);
var
  Required, Actual: TMethodDefinition;
  Base: TClassDefinition;
begin
  for Required in Contract.Methods do
  begin
    Actual := FindImplementation(Target, Required.Signature.Name);
    if (Actual = nil) or Actual.IsStatic or (Actual.Visibility <> viPublic) or
      not SameShape(Actual.Signature, Required.Signature) then
      Fail(Target, 'does not implement ' + string(Contract.Name) + '::' +
        string(Required.Signature.Name));
  end;
  for Base in Contract.Interfaces do
    CheckContract(Target, Base);
end;

procedure CheckOverrides(Definition: TClassDefinition);
var
  Method, Inherited_: TMethodDefinition;
  Item, Existing: TPropertyDefinition;
  Base: TClassDefinition;
begin
  Base := Definition.Parent;
  while Base <> nil do
  begin
    for Method in Definition.Methods do
    begin
      Inherited_ := Base.FindMethod(Method.Signature.Name);
      if (Inherited_ = nil) or (Inherited_.Visibility = viPrivate) or
        SameText(string(Method.Signature.Name), '__construct') then
        Continue;
      if (Method.IsStatic <> Inherited_.IsStatic) or
        (Method.Visibility > Inherited_.Visibility) or
        not SameShape(Method.Signature, Inherited_.Signature) then
        Fail(Definition, 'incompatible override of ' + string(Method.Signature.Name));
    end;
    for Item in Definition.Properties do
      if Base.FindProperty(Item.Name, Existing) and (Existing.Visibility <> viPrivate) then
        Fail(Definition, 'redeclares the property ' + string(Item.Name));
    Base := Base.Parent;
  end;
end;

procedure CheckOne(Classes: TClassRegistry; Index: Integer);
var
  Definition, Contract: TClassDefinition;

  procedure RequireEarlier(Other: TClassDefinition);
  var
    Position: Integer;
  begin
    Position := Classes.Items.IndexOf(Other);
    if (Position < 0) or (Position >= Index) then
      Fail(Definition, string(Other.Name) + ' must be registered first');
  end;

begin
  Definition := Classes.Items[Index];
  if Definition.Parent <> nil then
    RequireEarlier(Definition.Parent);
  for Contract in Definition.Interfaces do
    RequireEarlier(Contract);
  CheckOverrides(Definition);
  if Definition.Kind = ckClass then
    for Contract in Definition.Interfaces do
      CheckContract(Definition, Contract);
end;

procedure ValidateClasses(Classes: TClassRegistry);
var
  I: Integer;
begin
  for I := 0 to Classes.Items.Count - 1 do
    CheckOne(Classes, I);
end;

end.
