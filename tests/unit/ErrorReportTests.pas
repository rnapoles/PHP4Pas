unit ErrorReportTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Embed.Errors;

procedure ReadsRecord;
var
  Errors: TPhpErrors;
begin
  Errors := nil;
  Check(ParseErrorReport('ready'#10'3|RXJyb3I=|Ym9vbQ==|YS5waHA=|7'#10, Errors), 'header');
  CheckEquals(1, Length(Errors));
  Check(Errors[0].Kind = pekException, 'kind');
  Check((Errors[0].Message = 'boom') and (Errors[0].FileName = 'a.php'), 'text');
  CheckEquals(7, Errors[0].Line);
end;

procedure SkipsMalformedLines;
var
  Errors: TPhpErrors;
begin
  Errors := nil;
  ParseErrorReport('ready'#10'99|a|b|c|1'#10'junk'#10, Errors);
  CheckEquals(0, Length(Errors));
end;

procedure ReadsLintMessage;
var
  Errors: TPhpErrors;
begin
  Errors := nil;
  Check(ParseLintOutput('PHP Parse error: syntax error in C:\a in b\x.php on line 2', Errors), 'parsed');
  CheckEquals(2, Errors[0].Line);
end;

initialization
  Test('error report yields type, message, file and line', ReadsRecord);
  Test('error report skips malformed lines', SkipsMalformedLines);
  Test('lint output becomes a parse error', ReadsLintMessage);

end.
