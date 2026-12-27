/// Functions that receive and return arrays and call PHP callables.
unit ReportExtension;

{$I ../../../src/PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.PHPExtension, PhpExt.Components.FunctionParams;

type
  TReportModule = class(TComponent)
  private
    FExtension: TPHPExtension;
    procedure Total(Sender: TObject; Parameters: TFunctionParams;
      var ReturnValue: Variant);
    procedure GroupBy(Sender: TObject; Parameters: TFunctionParams;
      var ReturnValue: Variant);
  public
    constructor Create(AOwner: TComponent); override;
    property Extension: TPHPExtension read FExtension;
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils, System.Variants{$ELSE}SysUtils, Variants{$ENDIF},
  PhpExt.Core.Types, PhpExt.Core.Signature, PhpExt.Core.PhpArray,
  PhpExt.Core.Arrays, PhpExt.Core.ExtensionError,
  PhpExt.Components.PhpFunction, PhpExt.Components.FunctionParam,
  PhpExt.Components.VariantValues;

const
  MaxAmount = 1000000000000;

constructor TReportModule.Create(AOwner: TComponent);
var
  Fn: TPHPFunction;

  function Argument(const Name: string; Kind: TPhpType): TFunctionParam;
  begin
    Result := Fn.Parameters.Add;
    Result.Name := Name;
    Result.ParamType := Kind;
  end;

  procedure Declare(const Name: string; Handler: TPHPExecute);
  begin
    Fn := FExtension.Functions.Add;
    Fn.FunctionName := Name;
    Fn.OnExecute := Handler;
  end;

var
  Discount: TFunctionParam;
begin
  inherited;
  FExtension := TPHPExtension.Create(Self);
  FExtension.ModuleName := 'pas_report';

  Declare('order_total', Total);
  Argument('amounts', ptArray);
  Discount := Argument('discount', ptCallable);
  Discount.Optional := True;
  Discount.DefaultIsNull := True;

  Declare('order_group', GroupBy);
  Argument('orders', ptArray);
  Argument('keyOf', ptCallable);
end;

{ Sums integer cents; the optional callable receives the sum. }
procedure TReportModule.Total(Sender: TObject; Parameters: TFunctionParams;
  var ReturnValue: Variant);
var
  Items: IPhpArray;
  Item: TPhpValue;
  Sum: Int64;
  I: Integer;
begin
  Items := Parameters[0].AsArray;
  Sum := 0;
  for I := 0 to Items.Count - 1 do
  begin
    Item := Items.Value(I);
    if (Item.Kind <> pvInt) or (Item.Int < 0) or (Item.Int > MaxAmount - Sum) then
      raise EPhpExtension.Create('Amounts must be small non-negative integers');
    Inc(Sum, Item.Int);
  end;
  if Parameters[1].AsCallable <> nil then
    ReturnValue := Parameters[1].Call([Sum])
  else
    ReturnValue := Sum;
end;

{ Returns [key => [order, ...]], keys in order of first appearance. }
procedure TReportModule.GroupBy(Sender: TObject; Parameters: TFunctionParams;
  var ReturnValue: Variant);
var
  Orders, Groups, Group: IPhpArray;
  Existing: TPhpValue;
  Key: RawByteString;
  I: Integer;
begin
  Orders := Parameters[0].AsArray;
  Groups := NewPhpArray;
  for I := 0 to Orders.Count - 1 do
  begin
    { nested arrays go to the callable as PHP arrays }
    Key := UTF8Encode(VarToStr(Parameters[1].Call(
      [ArrayToVariant(ArrayOf(Orders.Value(I)))])));
    if Groups.TryGet(Key, Existing) then
      Group := ArrayOf(Existing)
    else
    begin
      Group := NewPhpArray;
      Groups.PutStr(Key, ArrayValue(Group));
    end;
    Group.Append(Orders.Value(I));
  end;
  ReturnValue := ArrayToVariant(Groups);
end;

end.
