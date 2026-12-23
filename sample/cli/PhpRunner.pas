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
  PhpExt.Components, CommandLine;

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
  end;

function ParseOptions: TOptions;
begin
  Result.First := 1;
  Result.Backend := pbAuto;
  Result.LintOnly := False;
  while Copy(Argument(Result.First), 1, 2) = '--' do
  begin
    if Argument(Result.First) = '--eval' then
      Result.Backend := pbEval
    else if Argument(Result.First) = '--lint' then
      Result.LintOnly := True
    else
      raise Exception.Create('Unknown option ' + Argument(Result.First));
    Inc(Result.First);
  end;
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
      Script.Variables.Add(Argument(I));
    Engine.LibraryPath := Argument(Options.First);
    Engine.Backend := Options.Backend;
    Engine.Active := True;
    Script.Engine := Engine;
    if Options.LintOnly then
      Script.CheckSyntax
    else
      Script.Execute;
    WriteOutput(Script.RawOutput);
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
      WriteLn(ErrOutput, 'Usage: phprun [--eval] [--lint] <php.exe | PHP library> ' +
        '<script.php> [name=value ...]');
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
