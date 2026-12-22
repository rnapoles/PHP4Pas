/// Bounds-safe replacement for the legacy zend_dynamic_array unit.
unit PhpExt.Core.DynamicArray;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};

type
  EDynamicArray = class(Exception);

  TSafeArray<T> = record
  private
    FItems: array of T;
    FCount: Integer;
    FLimit: Integer;
    procedure Grow;
  public
    procedure Init(ALimit: Integer);
    procedure Push(const Value: T);
    function Pop: T;
    function Get(Index: Integer): T;
    property Count: Integer read FCount;
  end;

implementation

procedure TSafeArray<T>.Init(ALimit: Integer);
begin
  if ALimit < 0 then
    raise EDynamicArray.Create('Limit must not be negative');
  FItems := nil;
  FCount := 0;
  FLimit := ALimit;
end;

procedure TSafeArray<T>.Grow;
var
  Capacity: Int64;
begin
  Capacity := Int64(Length(FItems)) * 2;
  if Capacity < 8 then
    Capacity := 8;
  if Capacity > FLimit then
    Capacity := FLimit;
  SetLength(FItems, Integer(Capacity));
end;

procedure TSafeArray<T>.Push(const Value: T);
begin
  if FCount >= FLimit then
    raise EDynamicArray.Create('Array limit exceeded');
  if FCount = Length(FItems) then
    Grow;
  FItems[FCount] := Value;
  Inc(FCount);
end;

function TSafeArray<T>.Pop: T;
begin
  if FCount = 0 then
    raise EDynamicArray.Create('Array is empty');
  Dec(FCount);
  Result := FItems[FCount];
  FItems[FCount] := Default(T);
end;

function TSafeArray<T>.Get(Index: Integer): T;
begin
  if (Index < 0) or (Index >= FCount) then
    raise EDynamicArray.Create('Index out of bounds');
  Result := FItems[Index];
end;

end.
