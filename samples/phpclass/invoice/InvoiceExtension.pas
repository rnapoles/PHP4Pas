/// An Invoice class for PHP, declared with TPHPExtension and TPHPClass.
unit InvoiceExtension;

{$I ../../../src/PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.PHPExtension, PhpExt.Components.PHPClass,
  PhpExt.Components.PHPClassInstance, PhpExt.Components.FunctionParams;

type
  /// Amounts are integer cents, so money is never rounded by accident.
  TInvoiceModule = class(TComponent)
  private
    FExtension: TPHPExtension;
    procedure Construct(Sender: TObject; Invoice: TPHPClassInstance;
      Parameters: TFunctionParams; var ReturnValue: Variant);
    procedure AddLine(Sender: TObject; Invoice: TPHPClassInstance;
      Parameters: TFunctionParams; var ReturnValue: Variant);
    procedure Total(Sender: TObject; Invoice: TPHPClassInstance;
      Parameters: TFunctionParams; var ReturnValue: Variant);
    procedure DeclareClass;
  public
    constructor Create(AOwner: TComponent); override;
    property Extension: TPHPExtension read FExtension;
  end;

implementation

uses
  PhpExt.Core.Signature, PhpExt.Core.Members, PhpExt.Core.ExtensionError,
  PhpExt.Components.PHPClassMethod, PhpExt.Components.ClassProperty,
  PhpExt.Components.FunctionParam;

const
  MaxCents = 1000000000000; { keeps every product and sum inside Int64 }
  MaxQuantity = 1000000;

constructor TInvoiceModule.Create(AOwner: TComponent);
begin
  inherited;
  FExtension := TPHPExtension.Create(Self);
  FExtension.ModuleName := 'pas_invoice';
  DeclareClass;
end;

procedure TInvoiceModule.DeclareClass;
var
  Invoice: TPHPClass;

  procedure Field(const Name: string; Kind: TPhpType; Visibility: TVisibility);
  var
    Item: TClassProperty;
  begin
    Item := Invoice.Properties.Add;
    Item.Name := Name;
    Item.PropertyType := Kind;
    Item.Visibility := Visibility;
  end;

  function Method(const Name: string; Handler: TPHPClassMethodExecute): TPHPClassMethod;
  begin
    Result := Invoice.Methods.Add;
    Result.Name := Name;
    Result.StrictTypes := True;
    Result.OnExecute := Handler;
  end;

  function Argument(Target: TPHPClassMethod; const Name: string;
    Kind: TPhpType): TFunctionParam;
  begin
    Result := Target.Parameters.Add;
    Result.Name := Name;
    Result.ParamType := Kind;
  end;

  procedure OptionalArgument(Target: TPHPClassMethod; const Name: string;
    Kind: TPhpType; const Default: string);
  var
    Item: TFunctionParam;
  begin
    Item := Argument(Target, Name, Kind);
    Item.Optional := True;
    Item.DefaultValue := Default;
  end;

var
  Target: TPHPClassMethod;
begin
  Invoice := TPHPClass.Create(Self);
  Invoice.PHPClassName := 'Invoice';
  Invoice.Extension := FExtension;
  Field('customer', ptString, viPublic);
  Field('cents', ptInt, viPrivate);
  Field('taxPercent', ptInt, viPrivate);

  Target := Method('__construct', Construct);
  Argument(Target, 'customer', ptString);
  OptionalArgument(Target, 'taxPercent', ptInt, '16');

  Target := Method('addLine', AddLine);
  Argument(Target, 'unitCents', ptInt);
  OptionalArgument(Target, 'quantity', ptInt, '1');

  Target.ReturnType := ptVoid;

  Method('total', Total).ReturnType := ptInt;
end;

procedure TInvoiceModule.Construct(Sender: TObject; Invoice: TPHPClassInstance;
  Parameters: TFunctionParams; var ReturnValue: Variant);
var
  Tax: Int64;
begin
  Tax := Parameters[1].Value;
  if (Tax < 0) or (Tax > 100) then
    raise EPhpExtension.Create('Tax must be between 0 and 100');
  Invoice['customer'] := Parameters[0].Value;
  Invoice['taxPercent'] := Tax;
end;

procedure TInvoiceModule.AddLine(Sender: TObject; Invoice: TPHPClassInstance;
  Parameters: TFunctionParams; var ReturnValue: Variant);
var
  Price, Quantity, Sum: Int64;
begin
  Price := Parameters[0].Value;
  Quantity := Parameters[1].Value;
  if (Price < 0) or (Price > MaxCents) or (Quantity < 1) or (Quantity > MaxQuantity) then
    raise EPhpExtension.Create('Price or quantity out of range');
  Sum := Invoice['cents'];
  if (Sum > MaxCents) or (Price > (MaxCents - Sum) div Quantity) then
    raise EPhpExtension.Create('Invoice total is too large');
  Invoice['cents'] := Sum + Price * Quantity;
end;

{ Half a cent rounds up. }
procedure TInvoiceModule.Total(Sender: TObject; Invoice: TPHPClassInstance;
  Parameters: TFunctionParams; var ReturnValue: Variant);
var
  Sum, Tax: Int64;
begin
  Sum := Invoice['cents'];
  Tax := Invoice['taxPercent'];
  ReturnValue := Sum + (Sum * Tax + 50) div 100;
end;

end.
