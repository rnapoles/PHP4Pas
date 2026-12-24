/// pas_map(array $items, callable $callback): array, keys preserved.
unit Sample.Map;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types,
  PhpExt.Core.ArgumentList;

function PasMap(const Args: IArgumentList): TPhpValue;

implementation

uses
  PhpExt.Core.Arrays,
  PhpExt.Core.PhpCallable, PhpExt.Core.PhpArray;

function PasMap(const Args: IArgumentList): TPhpValue;
var
  Source, Target: IPhpArray;
  Callback: IPhpCallable;
  Key: TPhpKey;
  Item: TPhpValue;
  I: Integer;
begin
  Source := Args.AsArray(0);
  Callback := Args.AsCallable(1);
  Target := NewPhpArray;
  for I := 0 to Source.Count - 1 do
  begin
    Key := Source.Key(I);
    Item := Callback.Call([Source.Value(I)]);
    if Key.IsString then
      Target.PutStr(Key.Str, Item)
    else
      Target.PutInt(Key.Int, Item);
  end;
  Result := ArrayValue(Target);
end;

end.
