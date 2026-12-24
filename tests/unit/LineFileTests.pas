unit LineFileTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  {$IFNDEF FPC}System.IOUtils,{$ENDIF}
  TestKit, PhpExt.Core.Types, Sample.LineFile,
  PhpExt.Core.ArgumentError;

procedure ReadsWhatWasWritten;
var F: TLineFile; Name: string; Line: RawByteString;
begin
{$IFDEF FPC}
  Name := GetTempFileName; { per-user directory }
{$ELSE}
  Name := TPath.GetTempFileName;
{$ENDIF}
  try
    F := TLineFile.Create(Name, 'w');
    try
      F.Write('a'#10#10'b');
    finally
      F.Free;
    end;
    F := TLineFile.Create(Name, 'r');
    try
      Check(F.ReadLine(Line) and (Line = 'a'), 'first');
      Check(F.ReadLine(Line) and (Line = ''), 'empty line');
      Check(F.ReadLine(Line) and (Line = 'b'), 'last');
      Check(not F.ReadLine(Line), 'end');
    finally
      F.Free;
    end;
  finally
    DeleteFile(Name);
  end;
end;

procedure BadMode;
begin
  TLineFile.Create('unused', 'x').Free;
end;

procedure RejectsMode;
begin
  CheckRaises(BadMode, EPhpArgument);
end;

initialization
  Test('line file reads back written lines', ReadsWhatWasWritten);
  Test('line file rejects an unknown mode', RejectsMode);

end.
