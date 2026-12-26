/// Interface, inheritance, class constants and static members.
unit PaymentsExtension;

{$I ../../../src/PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.PHPExtension, PhpExt.Components.FunctionParams,
  PhpExt.Components.PHPClassInstance, PhpExt.Components.PHPPropertyValues;

type
  /// interface Chargeable; class Payment implements it; CardPayment extends Payment.
  TPaymentsModule = class(TComponent)
  private
    FExtension: TPHPExtension;
    procedure DeclareTypes;
    procedure Refund(Sender: TObject; Statics: TPHPPropertyValues;
      Parameters: TFunctionParams; var ReturnValue: Variant);
    procedure Charge(Sender: TObject; Payment: TPHPClassInstance;
      Parameters: TFunctionParams; var ReturnValue: Variant);
    procedure CardCharge(Sender: TObject; Payment: TPHPClassInstance;
      Parameters: TFunctionParams; var ReturnValue: Variant);
  public
    constructor Create(AOwner: TComponent); override;
    property Extension: TPHPExtension read FExtension;
  end;

implementation

uses
  PhpExt.Core.Signature, PhpExt.Core.Members, PhpExt.Core.ExtensionError,
  PhpExt.Components.PHPClass, PhpExt.Components.PHPInterface,
  PhpExt.Components.PHPClassMethod, PhpExt.Components.ClassProperty,
  PhpExt.Components.Constant;

const
  MaxCents = 1000000000000;
  CardFeeCents = 30;

constructor TPaymentsModule.Create(AOwner: TComponent);
begin
  inherited;
  FExtension := TPHPExtension.Create(Self);
  FExtension.ModuleName := 'pas_payments';
  DeclareTypes;
end;

procedure TPaymentsModule.DeclareTypes;
var
  Contract: TPHPInterface;
  Payment, Card: TPHPClass;
  Method: TPHPClassMethod;
  Item: TClassProperty;
  Currency: TPHPConstant;
begin
  Contract := TPHPInterface.Create(Self);
  Contract.PHPInterfaceName := 'Chargeable';
  Contract.Methods.Add.Name := 'charge';
  Contract.Methods[0].Parameters.Add.Name := 'cents';
  Contract.Extension := FExtension;

  Payment := TPHPClass.Create(Self);
  Payment.PHPClassName := 'Payment';
  Payment.ImplementsInterfaces.Add('Chargeable');
  Payment.Extension := FExtension;
  Currency := Payment.Constants.Add;
  Currency.Name := 'CURRENCY';
  Currency.AsString := 'MXN';

  Item := Payment.Properties.Add;
  Item.Name := 'refunds';
  Item.PropertyType := ptInt;
  Item.Visibility := viProtected;
  Item.IsStatic := True;

  Method := Payment.Methods.Add;
  Method.Name := 'charge';
  Method.Parameters.Add.Name := 'cents';
  Method.Parameters[0].ParamType := ptInt;
  Method.OnExecute := Charge;
  Method := Payment.Methods.Add;
  Method.Name := 'refund';
  Method.IsStatic := True;
  Method.OnExecuteStatic := Refund;

  Card := TPHPClass.Create(Self);
  Card.PHPClassName := 'CardPayment';
  Card.ParentClass := 'Payment';
  Card.Extension := FExtension;
  Method := Card.Methods.Add;
  Method.Name := 'charge';
  Method.Parameters.Add.Name := 'cents';
  Method.Parameters[0].ParamType := ptInt;
  Method.OnExecute := CardCharge;
end;

procedure TPaymentsModule.Charge(Sender: TObject; Payment: TPHPClassInstance;
  Parameters: TFunctionParams; var ReturnValue: Variant);
var
  Cents: Int64;
begin
  Cents := Parameters[0].Value;
  if (Cents <= 0) or (Cents > MaxCents) then
    raise EPhpExtension.Create('Amount out of range');
  ReturnValue := Cents;
end;

procedure TPaymentsModule.CardCharge(Sender: TObject; Payment: TPHPClassInstance;
  Parameters: TFunctionParams; var ReturnValue: Variant);
begin
  Charge(Sender, Payment, Parameters, ReturnValue);
  ReturnValue := Int64(ReturnValue) + CardFeeCents;
end;

{ Counts refunds in a static property and returns the count so far. }
procedure TPaymentsModule.Refund(Sender: TObject; Statics: TPHPPropertyValues;
  Parameters: TFunctionParams; var ReturnValue: Variant);
var
  Count: Int64;
begin
  Count := Statics['refunds'];
  Inc(Count);
  Statics['refunds'] := Count;
  ReturnValue := Count;
end;

end.
