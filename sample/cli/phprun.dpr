program phprun;

{ Console host built on TPhpEngine and TPhpScript. No GUI is used.
  Usage: phprun [--eval] [--lint] <php.exe | PHP library> <script.php> [name=value ...]
  Exit code: 0 success, 1 script failed, 2 usage or host error. }

{$I ../../src/PhpExt.inc}
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}

{$IFDEF FPC}{$HINTS OFF}{$ENDIF} { units listed only for the IDE project are not hints worth showing }
uses
  {$IFDEF UNIX}cthreads, cwstring,{$ENDIF}
  CommandLine in 'CommandLine.pas',
  PhpRunner in 'PhpRunner.pas';

begin
  {$IF DEFINED(FPC) AND DEFINED(MSWINDOWS)}
  SetMultiByteConversionCodePage(CP_UTF8); { strings hold UTF-8, as in the LCL }
  SetMultiByteRTLFileSystemCodePage(CP_UTF8);
  {$IFEND}
  ExitCode := RunCommandLine;
end.
