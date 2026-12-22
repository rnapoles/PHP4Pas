/// Overflow-checked arithmetic. No function here raises or wraps around.
unit PhpExt.Core.SafeMath;

{$I ../PhpExt.inc}

interface

function TryAddInt64(A, B: Int64; out Sum: Int64): Boolean;
function TryMulSize(A, B: NativeUInt; out Product: NativeUInt): Boolean;
function TryAddSize(A, B: NativeUInt; out Sum: NativeUInt): Boolean;

implementation

function TryAddInt64(A, B: Int64; out Sum: Int64): Boolean;
begin
  Sum := 0;
  Result := not (((B > 0) and (A > High(Int64) - B)) or
                 ((B < 0) and (A < Low(Int64) - B)));
  if Result then
    Sum := A + B;
end;

function TryMulSize(A, B: NativeUInt; out Product: NativeUInt): Boolean;
begin
  Product := 0;
  Result := (B = 0) or (A <= High(NativeUInt) div B);
  if Result then
    Product := A * B;
end;

function TryAddSize(A, B: NativeUInt; out Sum: NativeUInt): Boolean;
begin
  Sum := 0;
  Result := A <= High(NativeUInt) - B;
  if Result then
    Sum := A + B;
end;

end.
