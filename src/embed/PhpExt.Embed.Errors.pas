/// Script errors as data, and the parsers that produce them. Engine independent.
unit PhpExt.Embed.Errors;

{$I ../PhpExt.inc}

interface

const
  MaxReportedErrors = 200;

type
  { the order is shared with the collector script: append only }
  TPhpErrorKind = (pekWarning, pekNotice, pekDeprecation, pekException,
    pekParse, pekFatal);

  TPhpError = record
    Kind: TPhpErrorKind;
    TypeName: string;   { E_WARNING, E_ERROR, or the exception class }
    Message: string;
    FileName: string;   { the script given by the host is called script.php }
    Line: Integer;
  end;

  TPhpErrors = array of TPhpError;

/// True when the collector ran. Malformed lines are skipped.
function ParseErrorReport(const Report: RawByteString; var Errors: TPhpErrors): Boolean;
/// Reads the message printed by a failed syntax check.
function ParseLintOutput(const Output: RawByteString; var Errors: TPhpErrors): Boolean;
function NewPhpError(Kind: TPhpErrorKind; const TypeName, Message, FileName: string;
  Line: Integer): TPhpError;
procedure AddPhpError(var Errors: TPhpErrors; const Error: TPhpError);
/// True when any error ended the script.
function HasFailure(const Errors: TPhpErrors): Boolean;
function FormatPhpError(const Error: TPhpError): string;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  {$IFNDEF FPC}System.NetEncoding{$ELSE}base64{$ENDIF};

const
  ReportHeader = 'ready';

function FromUtf8(const Value: RawByteString): string;
{$IFDEF FPC}
var
  Text: RawByteString;
begin
  Text := Value;
  SetCodePage(Text, CP_UTF8, False);
  Result := string(Text);
end;
{$ELSE}
begin
  Result := UTF8ToString(Value);
end;
{$ENDIF}

function Decode(const Value: string): string;
{$IFDEF FPC}
begin
  Result := FromUtf8(DecodeStringBase64(AnsiString(Value)));
end;
{$ELSE}
var
  Bytes: TBytes;
  Raw: RawByteString;
begin
  Bytes := TNetEncoding.Base64.DecodeStringToBytes(Value);
  SetLength(Raw, Length(Bytes));
  if Length(Bytes) > 0 then
    Move(Bytes[0], Raw[1], Length(Bytes));
  Result := FromUtf8(Raw);
end;
{$ENDIF}

function NewPhpError(Kind: TPhpErrorKind; const TypeName, Message, FileName: string;
  Line: Integer): TPhpError;
begin
  Result.Kind := Kind;
  Result.TypeName := TypeName;
  Result.Message := Message;
  Result.FileName := FileName;
  Result.Line := Line;
end;

procedure AddPhpError(var Errors: TPhpErrors; const Error: TPhpError);
begin
  if Length(Errors) >= MaxReportedErrors then
    Exit;
  SetLength(Errors, Length(Errors) + 1);
  Errors[High(Errors)] := Error;
end;

{ Format of a line: kind|type|message|file|line, texts in base64. }
procedure ParseLine(const Line: string; var Errors: TPhpErrors);
var
  Fields: TStringList;
  Kind, Number: Integer;
begin
  Fields := TStringList.Create;
  try
    Fields.Delimiter := '|';
    Fields.StrictDelimiter := True;
    Fields.DelimitedText := Line;
    if Fields.Count <> 5 then
      Exit;
    Kind := StrToIntDef(Fields[0], -1);
    Number := StrToIntDef(Fields[4], -1);
    if (Kind < Ord(Low(TPhpErrorKind))) or (Kind > Ord(High(TPhpErrorKind))) or
       (Number < 0) then
      Exit;
    try
      AddPhpError(Errors, NewPhpError(TPhpErrorKind(Kind), Decode(Fields[1]),
        Decode(Fields[2]), Decode(Fields[3]), Number));
    except
      on Exception do ; { the script can write to the report: ignore bad text }
    end;
  finally
    Fields.Free;
  end;
end;

function ParseErrorReport(const Report: RawByteString; var Errors: TPhpErrors): Boolean;
var
  Lines: TStringList;
  I: Integer;
begin
  Lines := TStringList.Create;
  try
    Lines.Text := string(AnsiString(Report)); { the report is pure ASCII }
    Result := (Lines.Count > 0) and (Lines[0] = ReportHeader);
    if Result then
      for I := 1 to Lines.Count - 1 do
        ParseLine(Lines[I], Errors);
  finally
    Lines.Free;
  end;
end;

{ "Parse error: <message> in <file> on line <n>" }
function ParseLintLine(const Line: string; var Errors: TPhpErrors): Boolean;
const
  InMark = ' in ';
  LineMark = ' on line ';
var
  Start, FileAt, LineAt, I, Number: Integer;
  Kind: TPhpErrorKind;
  TypeName: string;
begin
  Result := False;
  Kind := pekParse;
  TypeName := 'E_PARSE';
  Start := Pos('Parse error: ', Line);
  if Start > 0 then
    Inc(Start, Length('Parse error: '))
  else
  begin
    Start := Pos('Fatal error: ', Line);
    if Start = 0 then
      Exit;
    Inc(Start, Length('Fatal error: '));
    Kind := pekFatal;
    TypeName := 'E_COMPILE_ERROR';
  end;
  LineAt := Pos(LineMark, Line);
  FileAt := 0;
  for I := Start to LineAt - Length(InMark) do
    if Copy(Line, I, Length(InMark)) = InMark then
      FileAt := I; { the last one before the line number }
  if (LineAt = 0) or (FileAt = 0) then
    Exit;
  Number := StrToIntDef(Trim(Copy(Line, LineAt + Length(LineMark), MaxInt)), -1);
  if Number < 0 then
    Exit;
  AddPhpError(Errors, NewPhpError(Kind, TypeName,
    Trim(Copy(Line, Start, FileAt - Start)), 'script.php', Number));
  Result := True;
end;

function ParseLintOutput(const Output: RawByteString; var Errors: TPhpErrors): Boolean;
var
  Lines: TStringList;
  I: Integer;
begin
  Result := False;
  Lines := TStringList.Create;
  try
    Lines.Text := FromUtf8(Output);
    for I := 0 to Lines.Count - 1 do
      if ParseLintLine(Lines[I], Errors) then
        Exit(True);
  finally
    Lines.Free;
  end;
end;

function HasFailure(const Errors: TPhpErrors): Boolean;
var
  Error: TPhpError;
begin
  Result := False;
  for Error in Errors do
    if Error.Kind in [pekException, pekParse, pekFatal] then
      Exit(True);
end;

function FormatPhpError(const Error: TPhpError): string;
begin
  Result := Format('%s: %s in %s', [Error.TypeName, Error.Message, Error.FileName]);
  if Error.Line > 0 then
    Result := Result + ' on line ' + IntToStr(Error.Line);
end;

end.
