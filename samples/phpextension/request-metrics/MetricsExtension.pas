/// Functions, module events and a phpinfo() section with TPHPExtension.
unit MetricsExtension;

{$I ../../../src/PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Core.InfoTable,
  PhpExt.Components.PHPExtension, PhpExt.Components.FunctionParams;

type
  /// Counters of this PHP process, updated atomically for thread safe builds.
  TMetricsModule = class(TComponent)
  private
    FExtension: TPHPExtension;
    FRequests, FHits: Int64;
    procedure RequestStarted(Sender: TObject);
    procedure Describe(Sender: TObject; const Table: IInfoTable);
    procedure Hit(Sender: TObject; Parameters: TFunctionParams;
      var ReturnValue: Variant);
    procedure Requests(Sender: TObject; Parameters: TFunctionParams;
      var ReturnValue: Variant);
  public
    constructor Create(AOwner: TComponent); override;
    property Extension: TPHPExtension read FExtension;
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.Signature, PhpExt.Core.ExtensionError,
  PhpExt.Components.PhpFunction, PhpExt.Components.FunctionParam;

constructor TMetricsModule.Create(AOwner: TComponent);
var
  Fn: TPHPFunction;
  Argument: TFunctionParam;
begin
  inherited;
  FExtension := TPHPExtension.Create(Self);
  FExtension.ModuleName := 'pas_metrics';
  FExtension.OnRequestInit := RequestStarted;
  FExtension.OnModuleInfo := Describe;

  Fn := FExtension.Functions.Add;
  Fn.FunctionName := 'metrics_hit';
  Fn.OnExecute := Hit;
  Fn.StrictTypes := True;
  Fn.ReturnType := ptInt;
  Argument := Fn.Parameters.Add;
  Argument.Name := 'count';
  Argument.ParamType := ptInt;
  Argument.Optional := True;
  Argument.DefaultValue := '1';

  Fn := FExtension.Functions.Add;
  Fn.FunctionName := 'metrics_requests';
  Fn.OnExecute := Requests;
end;

procedure TMetricsModule.RequestStarted(Sender: TObject);
begin
  {$IFDEF FPC}InterlockedIncrement64(FRequests){$ELSE}AtomicIncrement(FRequests){$ENDIF};
end;

procedure TMetricsModule.Describe(Sender: TObject; const Table: IInfoTable);
begin
  Table.Row('Requests served', RawByteString(AnsiString(IntToStr(FRequests))));
end;

procedure TMetricsModule.Hit(Sender: TObject; Parameters: TFunctionParams;
  var ReturnValue: Variant);
const
  MaxStep = 1000000;
var
  Step: Int64;
begin
  Step := Parameters[0].Value;
  if (Step < 1) or (Step > MaxStep) then
    raise EPhpExtension.Create('Count must be between 1 and 1000000');
  ReturnValue :=
    {$IFDEF FPC}InterlockedExchangeAdd64(FHits, Step) + Step{$ELSE}AtomicIncrement(FHits, Step){$ENDIF};
end;

procedure TMetricsModule.Requests(Sender: TObject; Parameters: TFunctionParams;
  var ReturnValue: Variant);
begin
  ReturnValue := FRequests;
end;

end.
