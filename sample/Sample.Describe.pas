unit Sample.Describe;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types;

/// pas_describe(array $data): array{count: int, keys: list, data: array}
function PasDescribe(const Args: IArgumentList): TPhpValue;

implementation

uses
  PhpExt.Core.Arrays;

function PasDescribe(const Args: IArgumentList): TPhpValue;
var
  Data, Keys, Report: IPhpArray;
  Key: TPhpKey;
  I: Integer;
begin
  Data := Args.AsArray(0);
  Keys := NewPhpArray;
  for I := 0 to Data.Count - 1 do
  begin
    Key := Data.Key(I);
    if Key.IsString then
      Keys.Append(TPhpValue.FromString(Key.Str))
    else
      Keys.Append(TPhpValue.FromInt(Key.Int));
  end;
  Report := NewPhpArray;
  Report.PutStr('count', TPhpValue.FromInt(Data.Count));
  Report.PutStr('keys', TPhpValue.FromArray(Keys));
  Report.PutStr('data', TPhpValue.FromArray(Data));
  Result := TPhpValue.FromArray(Report);
end;

end.
