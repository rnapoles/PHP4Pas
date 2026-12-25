/// Records the events the tests expect.
unit ScriptHandlers;

{$I ../../src/PhpExt.inc}

interface

uses
  PhpExt.Components.FunctionParams, PhpExt.Components.ScriptErrors;

type
  THandlers = class
    ErrorText, LogText: string;
    ErrorKind: TPHPErrorType;
    Startups: Integer;
    procedure Join(Sender: TObject; Parameters: TFunctionParams;
      var ReturnValue: Variant);
    procedure ScriptError(Sender: TObject; AText: string; AType: TPHPErrorType;
      AFileName: string; ALineNo: Integer);
    procedure LogMessage(Sender: TObject; AText: string);
    procedure Startup(Sender: TObject);
  end;

implementation

uses
  {$IFNDEF FPC}System.Variants{$ELSE}Variants{$ENDIF};

procedure THandlers.Join(Sender: TObject; Parameters: TFunctionParams;
  var ReturnValue: Variant);
begin
  ReturnValue := VarToStr(Parameters[0].Value) + ':' + VarToStr(Parameters[1].Value);
end;

procedure THandlers.ScriptError(Sender: TObject; AText: string;
  AType: TPHPErrorType; AFileName: string; ALineNo: Integer);
begin
  ErrorText := AText;
  ErrorKind := AType;
end;

procedure THandlers.LogMessage(Sender: TObject; AText: string);
begin
  LogText := LogText + AText;
end;

procedure THandlers.Startup(Sender: TObject);
begin
  Inc(Startups);
end;

end.
