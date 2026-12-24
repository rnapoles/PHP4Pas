/// Buffered line reader and writer over a file. Independent of PHP.
unit Sample.LineFile;

{$I ../src/PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Core.Types;

const
  MaxLineBytes = 1024 * 1024;

type
  TLineFile = class
  private
    FStream: TFileStream;
    FBuffer: array[0..4095] of Byte;
    FUsed, FPos: Integer;
    FWritable: Boolean;
    function NextByte(out Value: Byte): Boolean;
  public
    /// Mode is r, w or a.
    constructor Create(const Path: string; const Mode: RawByteString);
    destructor Destroy; override;
    /// The line keeps its bytes but not the line feed. False at end of file.
    function ReadLine(out Line: RawByteString): Boolean;
    procedure Write(const Data: RawByteString);
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.ExtensionError, PhpExt.Core.ArgumentError;

constructor TLineFile.Create(const Path: string; const Mode: RawByteString);
var
  Flags: Word;
begin
  inherited Create;
  if (Mode <> 'r') and (Mode <> 'w') and (Mode <> 'a') then
    raise EPhpArgument.Create('Mode must be r, w or a');
  FWritable := Mode <> 'r';
  if Mode = 'r' then
    Flags := fmOpenRead or fmShareDenyNone
  else if (Mode = 'a') and FileExists(Path) then
    Flags := fmOpenReadWrite
  else
    Flags := fmCreate;
  try
    FStream := TFileStream.Create(Path, Flags);
  except
    on EStreamError do
      raise EPhpExtension.Create('Cannot open the file');
  end;
  if Mode = 'a' then
    FStream.Seek(0, soEnd);
end;

destructor TLineFile.Destroy;
begin
  FStream.Free;
  inherited;
end;

function TLineFile.NextByte(out Value: Byte): Boolean;
begin
  if FPos >= FUsed then
  begin
    FUsed := FStream.Read(FBuffer, SizeOf(FBuffer));
    FPos := 0;
  end;
  Result := FPos < FUsed;
  Value := 0;
  if Result then
  begin
    Value := FBuffer[FPos];
    Inc(FPos);
  end;
end;

function TLineFile.ReadLine(out Line: RawByteString): Boolean;
var
  Value: Byte;
  Len: Integer;
begin
  if FWritable then
    raise EPhpExtension.Create('The file is not open for reading');
  Line := '';
  Len := 0;
  Result := False;
  while NextByte(Value) do
  begin
    Result := True;
    if Value = 10 then
      Break;
    if Len >= MaxLineBytes then
      raise EPhpExtension.Create('Line is too long');
    if Len >= Length(Line) then
      SetLength(Line, Len * 2 + 128);
    Inc(Len);
    Line[Len] := AnsiChar(Value);
  end;
  SetLength(Line, Len);
end;

procedure TLineFile.Write(const Data: RawByteString);
begin
  if not FWritable then
    raise EPhpExtension.Create('The file is not open for writing');
  if Length(Data) > 0 then
    FStream.WriteBuffer(Data[1], Length(Data));
end;

end.
