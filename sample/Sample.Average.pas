unit Sample.Average;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types,
  PhpExt.Core.ArgumentList;

/// pas_average(array $numbers): ?float  (null for an empty array)
function PasAverage(const Args: IArgumentList): TPhpValue;
/// pas_scale(float $value, float $factor = 2.0): float
function PasScale(const Args: IArgumentList): TPhpValue;

implementation

uses
  PhpExt.Core.ArgumentError, PhpExt.Core.PhpArray;

function PasAverage(const Args: IArgumentList): TPhpValue;
var
  Numbers: IPhpArray;
  Item: TPhpValue;
  Total: Double;
  I: Integer;
begin
  Numbers := Args.AsArray(0);
  if Numbers.Count = 0 then
    Exit(TPhpValue.Null);
  Total := 0;
  for I := 0 to Numbers.Count - 1 do
  begin
    Item := Numbers.Value(I);
    case Item.Kind of
      pvInt: Total := Total + Item.Int;
      pvFloat: Total := Total + Item.Float;
    else
      raise EPhpArgument.Create('The array must contain only numbers');
    end;
  end;
  Result := TPhpValue.FromFloat(Total / Numbers.Count);
end;

function PasScale(const Args: IArgumentList): TPhpValue;
begin
  Result := TPhpValue.FromFloat(Args.AsFloat(0) * Args.AsFloat(1));
end;

end.
