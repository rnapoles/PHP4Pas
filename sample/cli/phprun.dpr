program phprun;

{ Console host built on TPhpEngine and TPhpScript. No GUI is used.
  Usage: phprun <php-embed-library> <script.php> [name=value ...]
  Exit code: 0 success, 1 script failed, 2 usage or host error. }

{$I ../../src/PhpExt.inc}
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}

uses
  {$IFDEF UNIX}cthreads, cwstring,{$ENDIF}
  PhpRunner in 'PhpRunner.pas';

begin
  ExitCode := RunCommandLine;
end.
