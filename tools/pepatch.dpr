program pepatch;

{ Usage: pepatch <extension.dll> <php8ts.dll | php8.dll>

  PHP on Windows refuses a module whose PE linker version is not compatible
  with the core's. FPC and Delphi write their own versions, so copy PHP's. }

{$I ../src/PhpExt.inc}
{$IFDEF MSWINDOWS}{$APPTYPE CONSOLE}{$ENDIF}

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF};

{ Offset of MajorLinkerVersion, followed by MinorLinkerVersion. }
function LinkerVersionOffset(Stream: TStream): Int64;
var
  Magic, OptionalMagic: Word;
  HeaderStart, Signature: Cardinal;
begin
  Stream.Position := 0;
  Magic := 0;
  Stream.ReadBuffer(Magic, SizeOf(Magic));
  if Magic <> $5A4D then
    raise Exception.Create('Not an executable image');
  Stream.Position := $3C;
  HeaderStart := 0;
  Stream.ReadBuffer(HeaderStart, SizeOf(HeaderStart));
  if Int64(HeaderStart) + 28 > Stream.Size then
    raise Exception.Create('Truncated image');
  Stream.Position := HeaderStart;
  Signature := 0;
  Stream.ReadBuffer(Signature, SizeOf(Signature));
  Stream.Position := Int64(HeaderStart) + 24; { signature + COFF header }
  OptionalMagic := 0;
  Stream.ReadBuffer(OptionalMagic, SizeOf(OptionalMagic));
  if (Signature <> $00004550) or ((OptionalMagic <> $10B) and (OptionalMagic <> $20B)) then
    raise Exception.Create('Not a PE image');
  Result := Int64(HeaderStart) + 26;
end;

procedure CopyLinkerVersion(const Target, Reference: string);
var
  Stream: TFileStream;
  Version: Word;
begin
  Stream := TFileStream.Create(Reference, fmOpenRead or fmShareDenyWrite);
  try
    Stream.Position := LinkerVersionOffset(Stream);
    Version := 0;
    Stream.ReadBuffer(Version, SizeOf(Version));
  finally
    Stream.Free;
  end;
  Stream := TFileStream.Create(Target, fmOpenReadWrite or fmShareExclusive);
  try
    Stream.Position := LinkerVersionOffset(Stream);
    Stream.WriteBuffer(Version, SizeOf(Version));
  finally
    Stream.Free;
  end;
  WriteLn(Format('%s: linker version set to %d.%d',
    [ExtractFileName(Target), Lo(Version), Hi(Version)]));
end;

begin
  if ParamCount <> 2 then
  begin
    WriteLn('Usage: pepatch <extension.dll> <php dll>');
    Halt(2);
  end;
  try
    CopyLinkerVersion(ParamStr(1), ParamStr(2));
  except
    on E: Exception do
    begin
      WriteLn('pepatch: ', E.Message);
      Halt(1);
    end;
  end;
end.
