program phprun;

{ Console host built on TPhpEngine and TPhpScript. No GUI is used.
  Usage: phprun [--eval] [--lint] <php.exe | PHP library> <script.php> [name=value ...]
  Exit code: 0 success, 1 script failed, 2 usage or host error. }

{$I ../../src/PhpExt.inc}
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}

uses
  {$IFDEF UNIX}cthreads, cwstring,{$ENDIF}
  {$IFNDEF FPC}System.SysUtils,{$ELSE}SysUtils,{$ENDIF}
  CommandLine in 'CommandLine.pas',
  PhpRunner in 'PhpRunner.pas';

begin
  try
    //WriteLn('*** Start ***');
    {$IF DEFINED(FPC) AND DEFINED(MSWINDOWS)}
    SetMultiByteConversionCodePage(CP_UTF8); { strings hold UTF-8, as in the LCL }
    SetMultiByteRTLFileSystemCodePage(CP_UTF8);
    {$IFEND}
    ExitCode := RunCommandLine;
    //WriteLn('*** End ***');
  except
    on E: Exception do
    begin
      WriteLn(E.ClassName + ': ' + E.Message);
      raise; // Re-raises the current exception up the call stack
    end;
  end;
end.
