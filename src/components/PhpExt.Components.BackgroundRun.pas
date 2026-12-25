/// One ExecuteAsync. It frees itself after reporting on the main thread.
unit PhpExt.Components.BackgroundRun;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Contracts, PhpExt.Embed.Context,
  PhpExt.Thread.BackgroundRuntime;

type
  TPhpRunDone = procedure(const Outcome: TPhpRunResult;
    Context: TPhpRunContext) of object;

  TPhpBackgroundRun = class
  private
    FRuntime: IPhpBackgroundRuntime;
    FCode: RawByteString;
    FContext: TPhpRunContext; { owned }
    FCollectErrors: Boolean;
    FPrelude: RawByteString;
    FOutcome: TPhpRunResult;
    FOnDone: TPhpRunDone;
    procedure Run;
    procedure Deliver;
  public
    constructor Create(const Runtime: IPhpBackgroundRuntime;
      const Code: RawByteString; Context: TPhpRunContext;
      const Prelude: RawByteString; CollectErrors: Boolean; OnDone: TPhpRunDone);
    destructor Destroy; override;
    procedure Start;
    /// The receiver is going away: finish silently. Main thread only.
    procedure Detach;
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Embed.Script, PhpExt.Embed.Errors, PhpExt.Embed.TempFile;

constructor TPhpBackgroundRun.Create(const Runtime: IPhpBackgroundRuntime;
  const Code: RawByteString; Context: TPhpRunContext;
  const Prelude: RawByteString; CollectErrors: Boolean; OnDone: TPhpRunDone);
begin
  inherited Create;
  FRuntime := Runtime;
  FCode := Code;
  FContext := Context; { a snapshot: the thread never sees the collections }
  FCollectErrors := CollectErrors;
  FPrelude := Prelude;
  FOnDone := OnDone;
end;

destructor TPhpBackgroundRun.Destroy;
begin
  FContext.Free;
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
var
  UserFile: string;
begin
  try
    UserFile := CreatePrivateFile(FCode);
    try
      FOutcome := RunScriptFile(FRuntime, UserFile, nil, FPrelude, FContext,
        FCollectErrors);
    finally
      DeleteFile(UserFile);
    end;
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
      FOnDone(FOutcome, FContext);
  finally
    Free;
  end;
end;

end.
