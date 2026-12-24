/// Command line handling for phprun.
unit PhpRunnerWithExe;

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

function Execute(const LibraryPath, FileName: string): Integer;
var
  Engine: TPhpEngine;
  Script: TPhpScript;
  I: Integer;
begin
  Engine := TPhpEngine.Create(nil);
  try
    Script := TPhpScript.Create(Engine); { freed with the engine }
    LoadCode(Script, FileName);
    for I := 3 to ParamCount do
      Script.Variables.AddRawString(Argument(I));
    Engine.LibraryPath := LibraryPath;
    Engine.Active := True;
    Script.Engine := Engine;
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
begin
  if ParamCount < 2 then
  begin
    WriteLn(ErrOutput, 'Usage: phprun <php.exe | php embed library> <script.php> [name=value ...]');
    Exit(ExitHostError);
  end;
  try
    Result := Execute(Argument(1), Argument(2));
  except
    on E: Exception do
    begin
      WriteLn(ErrOutput, 'phprun: ', E.Message);
      Result := ExitHostError;
    end;
  end;
end;

end.
