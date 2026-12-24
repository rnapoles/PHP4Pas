/// One ExecuteAsync. It frees itself after reporting on the main thread.
unit PhpExt.Components.BackgroundRun;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Contracts, PhpExt.Thread.BackgroundRuntime;

type
  TPhpRunDone = procedure(const Outcome: TPhpRunResult) of object;

  TPhpBackgroundRun = class
  private
    FRuntime: IPhpBackgroundRuntime;
    FCode: RawByteString;
    FVariables: TStringList;
    FOutcome: TPhpRunResult;
    FOnDone: TPhpRunDone;
    procedure Run;
    procedure Deliver;
  public
    constructor Create(const Runtime: IPhpBackgroundRuntime;
      const Code: RawByteString; Variables: TStrings; OnDone: TPhpRunDone);
    destructor Destroy; override;
    procedure Start;
    /// The receiver is going away: finish silently. Main thread only.
    procedure Detach;
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Embed.Script, PhpExt.Embed.Errors;

constructor TPhpBackgroundRun.Create(const Runtime: IPhpBackgroundRuntime;
  const Code: RawByteString; Variables: TStrings; OnDone: TPhpRunDone);
begin
  inherited Create;
  FRuntime := Runtime;
  FCode := Code;
  FVariables := TStringList.Create;
  FVariables.Assign(Variables); { the script thread never sees the original }
  FOnDone := OnDone;
end;

destructor TPhpBackgroundRun.Destroy;
begin
  FVariables.Free;
  inherited;
end;

procedure TPhpBackgroundRun.Start;
begin
  FRuntime.Post(Run);
end;

procedure TPhpBackgroundRun.Detach;
begin
  FOnDone := nil;
end;

procedure TPhpBackgroundRun.Run;
begin
  try
    FOutcome := RunScript(FRuntime, FCode, FVariables);
  except
    on E: Exception do
    begin
      FOutcome.Success := False;
      FOutcome.Output := '';
      FOutcome.ErrorsCollected := True;
      FOutcome.Errors := nil;
      AddPhpError(FOutcome.Errors,
        NewPhpError(pekFatal, E.ClassName, E.Message, '', 0));
    end;
  end;
  TThread.Queue(nil, Deliver);
end;

procedure TPhpBackgroundRun.Deliver;
begin
  try
    if Assigned(FOnDone) then
      FOnDone(FOutcome);
  finally
    Free;
  end;
end;

end.
