/// Minimal portable test runner for FPC and Delphi.
unit TestKit;

{$I ../../src/PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};

type
  TTestProc = procedure;

procedure Test(const Name: string; Proc: TTestProc);
procedure Check(Condition: Boolean; const Message: string);
procedure CheckEquals(Expected, Actual: Int64); overload;
procedure CheckEquals(const Expected, Actual: RawByteString); overload;
procedure CheckRaises(Proc: TTestProc; ExceptionType: ExceptClass);
function RunTests: Integer;

implementation

type
  ECheckFailed = class(Exception);
  TCase = record
    Name: string;
    Proc: TTestProc;
  end;

var
  Cases: array of TCase;

procedure Test(const Name: string; Proc: TTestProc);
begin
  SetLength(Cases, Length(Cases) + 1);
  Cases[High(Cases)].Name := Name;
  Cases[High(Cases)].Proc := Proc;
end;

procedure Check(Condition: Boolean; const Message: string);
begin
  if not Condition then
    raise ECheckFailed.Create(Message);
end;

procedure CheckEquals(Expected, Actual: Int64);
begin
  Check(Expected = Actual, Format('expected %d, got %d', [Expected, Actual]));
end;

procedure CheckEquals(const Expected, Actual: RawByteString);
begin
  Check(Expected = Actual, 'strings differ');
end;

procedure CheckRaises(Proc: TTestProc; ExceptionType: ExceptClass);
begin
  try
    Proc;
  except
    on E: Exception do
    begin
      Check(E is ExceptionType, 'unexpected exception ' + E.ClassName);
      Exit;
    end;
  end;
  Check(False, 'expected ' + ExceptionType.ClassName);
end;

function RunTests: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to High(Cases) do
    try
      Cases[I].Proc;
      WriteLn('PASS ', Cases[I].Name);
    except
      on E: Exception do
      begin
        Inc(Result);
        WriteLn('FAIL ', Cases[I].Name, ': ', E.Message);
      end;
    end;
  WriteLn(Length(Cases), ' tests, ', Result, ' failed');
end;

end.
