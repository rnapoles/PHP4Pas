/// Command line handling for phprun.
unit PhpRunner;

{$I ../../src/PhpExt.inc}

interface

function RunCommandLine: Integer;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
{$IFDEF MSWINDOWS}
  {$IFNDEF FPC}Winapi.Windows{$ELSE}Windows{$ENDIF},
{$ENDIF}
  PhpExt.Core.Limits, PhpExt.Embed.Errors, CommandLine,
  PhpExt.Components.Engine, PhpExt.Components.Script;

const
  ExitSuccess = 0;
  ExitScriptFailed = 1;
  ExitHostError = 2;

{ Writes the bytes unchanged: no code page conversion. }
procedure WriteOutput(const Data: RawByteString);
var
  Stream: THandleStream;
begin
  if Length(Data) = 0 then
    Exit;
  Stream := THandleStream.Create(
    {$IFDEF MSWINDOWS}GetStdHandle(STD_OUTPUT_HANDLE){$ELSE}1{$ENDIF});
  try
    Stream.WriteBuffer(Data[1], Length(Data));
  finally
    Stream.Free;
  end;
end;

procedure WriteErrors(const Errors: TPhpErrors);
var
  Error: TPhpError;
begin
  for Error in Errors do
    WriteLn(ErrOutput, FormatPhpError(Error));
end;

procedure LoadCode(Script: TPhpScript; const FileName: string);
begin
  {$IFDEF FPC}
  Script.Code.LoadFromFile(FileName); { bytes are kept as they are }
  {$ELSE}
  Script.Code.LoadFromFile(FileName, TEncoding.UTF8);
  {$ENDIF}
end;

type
  TOptions = record
    First: Integer; { index of the library argument }
    Backend: TPhpBackend;
    LintOnly: Boolean;
    Limits: TScriptLimits;
  end;

{ True for --name=value, which returns the value. }
function Takes(const Option, Name: string; out Value: string): Boolean;
begin
  Result := Copy(Option, 1, Length(Name) + 1) = Name + '=';
  Value := Copy(Option, Length(Name) + 2, MaxInt);
end;

procedure ApplyOption(var Options: TOptions; const Option: string);
var
  Value: string;
  Count: Integer;
begin
  if Option = '--eval' then
    Options.Backend := pbEval
  else if Option = '--lint' then
    Options.LintOnly := True
  else if Option = '--no-exec' then
    Options.Limits.BlockProcesses := True
  else if Takes(Option, '--timeout', Value) then
    Options.Limits.TimeoutSeconds := StrToInt(Value)
  else if Takes(Option, '--memory', Value) then
    Options.Limits.MemoryLimitMB := StrToInt(Value)
  else if Takes(Option, '--basedir', Value) then
  begin
    Count := Length(Options.Limits.OpenBaseDirs);
    SetLength(Options.Limits.OpenBaseDirs, Count + 1);
    Options.Limits.OpenBaseDirs[Count] := Value;
  end
  else if Takes(Option, '--disable', Value) then { one function per option }
  begin
    Count := Length(Options.Limits.DisabledFunctions);
    SetLength(Options.Limits.DisabledFunctions, Count + 1);
    Options.Limits.DisabledFunctions[Count] := Value;
  end
  else
    raise Exception.Create('Unknown option ' + Option);
end;

function ParseOptions: TOptions;
begin
  Result.First := 1;
  Result.Backend := pbAuto;
  Result.LintOnly := False;
  Result.Limits := TScriptLimits.None;
  while Copy(Argument(Result.First), 1, 2) = '--' do
  begin
    ApplyOption(Result, Argument(Result.First));
    Inc(Result.First);
  end;
end;

procedure ApplyLimits(Engine: TPhpEngine; const Limits: TScriptLimits);
var
  Item: string;
begin
  Engine.TimeoutSeconds := Limits.TimeoutSeconds;
  Engine.MemoryLimitMB := Limits.MemoryLimitMB;
  Engine.BlockProcesses := Limits.BlockProcesses;
  for Item in Limits.OpenBaseDirs do
    Engine.OpenBaseDirs.Add(Item);
  for Item in Limits.DisabledFunctions do
    Engine.DisabledFunctions.Add(Item);
end;

function Execute(const Options: TOptions): Integer;
var
  Engine: TPhpEngine;
  Script: TPhpScript;
  I: Integer;
begin
  Engine := TPhpEngine.Create(nil);
  try
    Script := TPhpScript.Create(Engine); { freed with the engine }
    LoadCode(Script, Argument(Options.First + 1));
    for I := Options.First + 2 to ParamCount do
      Script.Variables.AddRawString(Argument(I));
    Engine.LibraryPath := Argument(Options.First);
    Engine.Backend := Options.Backend;
    ApplyLimits(Engine, Options.Limits);
    Engine.Active := True;
    Script.Engine := Engine;
    if Options.LintOnly then
      Script.CheckSyntax
    else
      Script.Execute;
    WriteOutput(Script.RawOutput);
    WriteErrors(Script.Errors);
    if Script.Succeeded then
      Result := ExitSuccess
    else
      Result := ExitScriptFailed;
  finally
    Engine.Free;
  end;
end;

function RunCommandLine: Integer;
var
  Options: TOptions;
begin
  try
    Options := ParseOptions;
    if ParamCount < Options.First + 1 then
    begin
      WriteLn(ErrOutput, 'Usage: phprun [--eval] [--lint] [--timeout=S] [--memory=MB] ' +
        '[--basedir=DIR] [--disable=FUNCTION] [--no-exec] ' +
        '<php.exe | PHP library> <script.php> [name=value ...]');
      Exit(ExitHostError);
    end;
    Result := Execute(Options);
  except
    on E: Exception do
    begin
      WriteLn(ErrOutput, 'phprun: ', E.Message);
      Result := ExitHostError;
    end;
  end;
end;

end.
