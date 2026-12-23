unit ArgumentQuotingTests;

{$I ../../src/PhpExt.inc}

interface

implementation

uses
  TestKit, PhpExt.Process.Launcher;

procedure QuotesSpacesAndQuotes;
begin
  Check(QuoteWindowsArgument('plain') = 'plain', 'plain');
  Check(QuoteWindowsArgument('a b') = '"a b"', 'space');
  Check(QuoteWindowsArgument('a"b') = '"a\"b"', 'quote');
  Check(QuoteWindowsArgument('c:\x y\') = '"c:\x y\\"', 'trailing backslash');
end;

initialization
  Test('windows arguments are quoted', QuotesSpacesAndQuotes);

end.
