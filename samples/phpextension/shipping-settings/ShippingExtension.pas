/// Module constants and php.ini settings with TPHPExtension.
unit ShippingExtension;

{$I ../../../src/PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.PHPExtension, PhpExt.Components.FunctionParams;

type
  TShippingModule = class(TComponent)
  private
    FExtension: TPHPExtension;
    procedure Declare_(const Name, DefaultValue: string);
    procedure Cost(Sender: TObject; Parameters: TFunctionParams;
      var ReturnValue: Variant);
  public
    constructor Create(AOwner: TComponent); override;
    property Extension: TPHPExtension read FExtension;
  end;

implementation

uses
  PhpExt.Core.Signature, PhpExt.Core.ExtensionError,
  PhpExt.Components.PhpFunction, PhpExt.Components.Constant,
  PhpExt.Components.PHPIniEntry;

const
  FlatRate = 'pas_shipping.flat_rate_cents';
  FreeFrom = 'pas_shipping.free_from_cents';

constructor TShippingModule.Create(AOwner: TComponent);
var
  Constant: TPHPConstant;
  Fn: TPHPFunction;
begin
  inherited;
  FExtension := TPHPExtension.Create(Self);
  FExtension.ModuleName := 'pas_shipping';
  Declare_(FlatRate, '9900');
  Declare_(FreeFrom, '50000');

  Constant := FExtension.Constants.Add;
  Constant.Name := 'PAS_SHIPPING_API';
  Constant.ConstantType := ptInt;
  Constant.AsInteger := 1;

  Fn := FExtension.Functions.Add;
  Fn.FunctionName := 'shipping_cost';
  Fn.Parameters.Add.Name := 'orderCents';
  Fn.Parameters[0].ParamType := ptInt;
  Fn.OnExecute := Cost;
end;

procedure TShippingModule.Declare_(const Name, DefaultValue: string);
var
  Entry: TPHPIniEntry;
begin
  Entry := FExtension.IniEntries.Add;
  Entry.Name := Name;
  Entry.DefaultValue := DefaultValue;
end;

procedure TShippingModule.Cost(Sender: TObject; Parameters: TFunctionParams;
  var ReturnValue: Variant);
var
  Order: Int64;
begin
  Order := Parameters[0].Value;
  if Order < 0 then
    raise EPhpExtension.Create('Order total must not be negative');
  if Order >= FExtension.IniInteger(FreeFrom) then
    ReturnValue := 0
  else
    ReturnValue := FExtension.IniInteger(FlatRate);
end;

end.
