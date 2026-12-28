/// Builds argument lists so features are tested without PHP.
unit TestArguments;

{$I ../../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types,
  PhpExt.Core.ArgumentList;

/// Binds the values to untyped parameters, one per value.
function Args(const Values: array of TPhpValue): IArgumentList;
function IntList(const Values: array of Int64): TPhpValue;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.Signature, PhpExt.Core.Arguments, PhpExt.Core.Arrays,
  PhpExt.Core.PhpArray;

function Args(const Values: array of TPhpValue): IArgumentList;
var
  Params: array of TPhpParam;
  Present: array of Boolean;
  Signature: TPhpSignature;
  I: Integer;
begin
  Params := nil;
  SetLength(Params, Length(Values));
  Present := nil;
  SetLength(Present, Length(Values));
  for I := 0 to High(Values) do
  begin
    Params[I] := Param(RawByteString(AnsiString('p' + IntToStr(I))), ptMixed);
    Present[I] := True;
  end;
  Signature := TPhpSignature.Create('test', Params, ptMixed);
  try
    Result := BindArguments(Signature, Values, Present);
  finally
    Signature.Free;
  end;
end;

function IntList(const Values: array of Int64): TPhpValue;
var
  List: IPhpArray;
  I: Integer;
begin
  List := NewPhpArray;
  for I := 0 to High(Values) do
    List.Append(TPhpValue.FromInt(Values[I]));
  Result := ArrayValue(List);
end;

end.
