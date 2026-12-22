/// In-memory IArgumentList so features are tested without PHP.
unit FakeArguments;

{$I ../../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types;

function IntArgs(const Values: array of Int64): IArgumentList;
function StringArgs(const Value: RawByteString): IArgumentList;
function ArrayArgs(const Values: array of Int64): IArgumentList;

implementation

type
  TFake = class(TInterfacedObject, IArgumentList)
    Ints: TInt64Array;
    Str: RawByteString;
    function Count: Integer;
    function AsInt(Index: Integer): Int64;
    function AsString(Index: Integer): RawByteString;
    function AsIntArray(Index: Integer): TInt64Array;
  end;

function TFake.Count: Integer;
begin
  Result := Length(Ints);
end;

function TFake.AsInt(Index: Integer): Int64;
begin
  Result := Ints[Index];
end;

function TFake.AsString(Index: Integer): RawByteString;
begin
  Result := Str;
end;

function TFake.AsIntArray(Index: Integer): TInt64Array;
begin
  Result := Ints;
end;

function MakeFake(const Values: array of Int64): TFake;
var
  I: Integer;
begin
  Result := TFake.Create;
  SetLength(Result.Ints, Length(Values));
  for I := 0 to High(Values) do
    Result.Ints[I] := Values[I];
end;

function IntArgs(const Values: array of Int64): IArgumentList;
begin
  Result := MakeFake(Values);
end;

function ArrayArgs(const Values: array of Int64): IArgumentList;
begin
  Result := MakeFake(Values);
end;

function StringArgs(const Value: RawByteString): IArgumentList;
var
  Fake: TFake;
begin
  Fake := MakeFake([]);
  Fake.Str := Value;
  Result := Fake;
end;

end.
