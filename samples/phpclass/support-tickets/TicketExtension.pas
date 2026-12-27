/// PHP objects created from Pascal with TPHPClass.ProduceInstance.
unit TicketExtension;

{$I ../../../src/PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.PHPExtension, PhpExt.Components.PHPClass,
  PhpExt.Components.PHPClassInstance, PhpExt.Components.FunctionParams;

type
  /// ticket_open() is a factory function; Ticket::followUp() a factory method.
  TTicketModule = class(TComponent)
  private
    FExtension: TPHPExtension;
    FTicket: TPHPClass;
    procedure DeclareTicket;
    procedure DeclareFactory;
    function NewTicket(const Title: string; Priority: Integer): Variant;
    procedure OpenTicket(Sender: TObject; Parameters: TFunctionParams;
      var ReturnValue: Variant);
    procedure FollowUp(Sender: TObject; Ticket: TPHPClassInstance;
      Parameters: TFunctionParams; var ReturnValue: Variant);
  public
    constructor Create(AOwner: TComponent); override;
    property Extension: TPHPExtension read FExtension;
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils, System.Variants{$ELSE}SysUtils, Variants{$ENDIF},
  PhpExt.Core.Signature, PhpExt.Core.ExtensionError,
  PhpExt.Components.ClassProperty, PhpExt.Components.PHPClassMethod,
  PhpExt.Components.PhpFunction, PhpExt.Components.FunctionParam;

const
  HighestPriority = 3;

constructor TTicketModule.Create(AOwner: TComponent);
begin
  inherited;
  FExtension := TPHPExtension.Create(Self);
  FExtension.ModuleName := 'pas_tickets';
  DeclareTicket;
  DeclareFactory;
end;

procedure TTicketModule.DeclareTicket;

  procedure Field(const Name: string; Kind: TPhpType);
  var
    Item: TClassProperty;
  begin
    Item := FTicket.Properties.Add;
    Item.Name := Name;
    Item.PropertyType := Kind;
  end;

var
  Method: TPHPClassMethod;
begin
  FTicket := TPHPClass.Create(Self);
  FTicket.PHPClassName := 'Ticket';
  FTicket.Extension := FExtension;
  Field('title', ptString);
  Field('priority', ptInt);

  Method := FTicket.Methods.Add;
  Method.Name := 'followUp';
  Method.OnExecute := FollowUp;
end;

procedure TTicketModule.DeclareFactory;
var
  Factory: TPHPFunction;
  Argument: TFunctionParam;
begin
  Factory := FExtension.Functions.Add;
  Factory.FunctionName := 'ticket_open';
  Factory.OnExecute := OpenTicket;
  Argument := Factory.Parameters.Add;
  Argument.Name := 'title';
  Argument.ParamType := ptString;
end;

{ The one place that knows how a ticket is initialised. }
function TTicketModule.NewTicket(const Title: string; Priority: Integer): Variant;
var
  Ticket: TPHPClassInstance;
begin
  Ticket := FTicket.ProduceInstance;
  try
    Ticket['title'] := Title;
    Ticket['priority'] := Priority;
    Result := Ticket.ToVariant;
  finally
    Ticket.Free;
  end;
end;

procedure TTicketModule.OpenTicket(Sender: TObject; Parameters: TFunctionParams;
  var ReturnValue: Variant);
var
  Title: string;
begin
  Title := Parameters[0].Value;
  if Trim(Title) = '' then
    raise EPhpExtension.Create('A ticket needs a title');
  ReturnValue := NewTicket(Title, 1);
end;

procedure TTicketModule.FollowUp(Sender: TObject; Ticket: TPHPClassInstance;
  Parameters: TFunctionParams; var ReturnValue: Variant);
var
  Priority: Integer;
begin
  Priority := Ticket['priority'];
  if Priority < HighestPriority then
    Inc(Priority);
  ReturnValue := NewTicket('Follow-up: ' + VarToStr(Ticket['title']), Priority);
end;

end.
