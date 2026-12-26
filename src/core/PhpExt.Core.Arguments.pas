/// Applies a signature to the passed values: arity, types, null and defaults.
unit PhpExt.Core.Arguments;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Types, PhpExt.Core.Signature,
  PhpExt.Core.ArgumentList;

/// Present[i] is False for a parameter skipped by a named-argument call.
function BindArguments(Signature: TPhpSignature;
  const Passed: array of TPhpValue; const Present: array of Boolean): IArgumentList;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.ExtensionError, PhpExt.Core.ArgumentError, PhpExt.Core.TypeMismatch, PhpExt.Core.ArgumentCount,
  PhpExt.Core.PhpCallable, PhpExt.Core.PhpArray;

type
  TSlot = record
    Value, Output: TPhpValue;
    Supplied, Changed: Boolean;
    Declared: TPhpParam;
  end;

  TArguments = class(TInterfacedObject, IArgumentList)
  private
    FSlots: array of TSlot;
    procedure CheckIndex(Index: Integer);
    function Typed(Index: Integer; Kind: TPhpType): TPhpValue;
  public
    function Count: Integer;
    function Supplied(Index: Integer): Boolean;
    function Value(Index: Integer): TPhpValue;
    function IsNull(Index: Integer): Boolean;
    function AsBool(Index: Integer): Boolean;
    function AsInt(Index: Integer): Int64;
    function AsFloat(Index: Integer): Double;
    function AsString(Index: Integer): RawByteString;
    function AsArray(Index: Integer): IPhpArray;
    function AsCallable(Index: Integer): IPhpCallable;
    procedure SetRef(Index: Integer; const NewValue: TPhpValue);
    function TryGetRef(Index: Integer; out NewValue: TPhpValue): Boolean;
  end;

procedure TArguments.CheckIndex(Index: Integer);
begin
  if (Index < 0) or (Index >= Length(FSlots)) then
    raise EPhpExtension.Create('Argument index out of bounds');
end;

function TArguments.Count: Integer;
begin
  Result := Length(FSlots);
end;

function TArguments.Supplied(Index: Integer): Boolean;
begin
  CheckIndex(Index);
  Result := FSlots[Index].Supplied;
end;

function TArguments.Value(Index: Integer): TPhpValue;
begin
  CheckIndex(Index);
  Result := FSlots[Index].Value;
end;

function TArguments.IsNull(Index: Integer): Boolean;
begin
  Result := Value(Index).Kind = pvNull;
end;

function TArguments.Typed(Index: Integer; Kind: TPhpType): TPhpValue;
begin
  Result := Value(Index);
  if not Accepts(Kind, False, Result) then
    raise EPhpArgument.CreateFmt('Argument #%d is not of type %s',
      [Index + 1, TypeName(Kind)]);
end;

function TArguments.AsBool(Index: Integer): Boolean;
begin
  Result := Typed(Index, ptBool).Int <> 0;
end;

function TArguments.AsInt(Index: Integer): Int64;
begin
  Result := Typed(Index, ptInt).Int;
end;

function TArguments.AsFloat(Index: Integer): Double;
var
  Item: TPhpValue;
begin
  Item := Typed(Index, ptFloat);
  if Item.Kind = pvInt then
    Result := Item.Int
  else
    Result := Item.Float;
end;

function TArguments.AsCallable(Index: Integer): IPhpCallable;
begin
  Result := CallableOf(Typed(Index, ptCallable));
end;

function TArguments.AsString(Index: Integer): RawByteString;
begin
  Result := Typed(Index, ptString).Str;
end;

function TArguments.AsArray(Index: Integer): IPhpArray;
begin
  Result := ArrayOf(Typed(Index, ptArray));
end;

procedure TArguments.SetRef(Index: Integer; const NewValue: TPhpValue);
begin
  CheckIndex(Index);
  with FSlots[Index] do
  begin
    if not Declared.ByRef then
      raise EPhpExtension.Create('Parameter is not by reference');
    if not Accepts(Declared.Kind, Declared.Nullable, NewValue) then
      raise EPhpExtension.Create('Value does not match the parameter type');
    Output := NewValue;
    Changed := True;
  end;
end;

function TArguments.TryGetRef(Index: Integer; out NewValue: TPhpValue): Boolean;
begin
  CheckIndex(Index);
  { nothing to write back when the caller passed no variable }
  Result := FSlots[Index].Changed and FSlots[Index].Supplied;
  NewValue := FSlots[Index].Output;
end;

procedure RaiseMismatch(Signature: TPhpSignature; Index: Integer;
  const Declared: TPhpParam);
var
  Text: string;
begin
  Text := Format('Argument #%d ($%s) must be of type %s',
    [Index + 1, string(Declared.Name), TypeName(Declared.Kind)]);
  if Signature.TypeErrors then
    raise EPhpTypeMismatch.Create(Text);
  raise EPhpArgument.Create(Text);
end;

procedure RaiseTooFew(Signature: TPhpSignature; Given: Integer);
var
  Text: string;
begin
  Text := Format('%s() expects at least %d argument(s), %d given',
    [string(Signature.Name), Signature.Required, Given]);
  if Signature.TypeErrors then
    raise EPhpArgumentCount.Create(Text);
  raise EPhpArgument.Create(Text);
end;

function BindArguments(Signature: TPhpSignature;
  const Passed: array of TPhpValue; const Present: array of Boolean): IArgumentList;
var
  Args: TArguments;
  Declared: TPhpParam;
  I: Integer;
begin
  Args := TArguments.Create;
  Result := Args;
  if (Length(Passed) > Signature.Count) or (Length(Passed) <> Length(Present)) then
    raise EPhpArgument.CreateFmt('%s() expects at most %d argument(s), %d given',
      [string(Signature.Name), Signature.Count, Length(Passed)]);
  SetLength(Args.FSlots, Signature.Count);
  for I := 0 to Signature.Count - 1 do
  begin
    Declared := Signature[I];
    Args.FSlots[I].Declared := Declared;
    Args.FSlots[I].Supplied := (I < Length(Passed)) and Present[I];
    if Args.FSlots[I].Supplied then
    begin
      if not Accepts(Declared.Kind, Declared.Nullable, Passed[I]) then
        RaiseMismatch(Signature, I, Declared);
      Args.FSlots[I].Value := Passed[I];
    end
    else if Declared.Optional then
      Args.FSlots[I].Value := Declared.Default
    else
      RaiseTooFew(Signature, Length(Passed));
  end;
end;

end.
