/// The Pascal object wrapped by the PHP class; knows nothing about PHP.
unit JournalFile;

{$I ../../../src/PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF};

type
  TJournalFile = class
  private
    FStream: TFileStream;
    FLines: Int64;
  public
    /// Creates the file when missing and appends otherwise.
    constructor Create(const Path: string);
    destructor Destroy; override;
    /// Returns the number of lines this object has written.
    function Append(const Line: RawByteString): Int64;
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.ExtensionError;

constructor TJournalFile.Create(const Path: string);
var
  Mode: Word;
begin
  inherited Create;
  Mode := fmOpenReadWrite or fmShareDenyNone;
  if not FileExists(Path) then
    Mode := fmCreate;
  try
    FStream := TFileStream.Create(Path, Mode);
    FStream.Seek(0, soEnd);
  except
    on Exception do
      raise EPhpExtension.Create('Cannot open the journal');
  end;
end;

destructor TJournalFile.Destroy;
begin
  FStream.Free;
  inherited;
end;

function TJournalFile.Append(const Line: RawByteString): Int64;
var
  Data: RawByteString;
begin
  if (Pos(RawByteString(#10), Line) > 0) or (Pos(RawByteString(#13), Line) > 0) then
    raise EPhpExtension.Create('A journal line cannot contain line breaks');
  Data := Line;
  SetLength(Data, Length(Data) + 1);
  Data[Length(Data)] := #10;
  FStream.WriteBuffer(Data[1], Length(Data));
  Inc(FLines);
  Result := FLines;
end;

end.
