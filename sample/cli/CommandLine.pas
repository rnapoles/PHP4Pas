/// Command line arguments without code page loss on Windows.
unit CommandLine;

{$I ../../src/PhpExt.inc}

interface

function Argument(Index: Integer): string;

implementation

{$IF DEFINED(FPC) AND DEFINED(MSWINDOWS)}
uses
  Windows;

function CommandLineToArgvW(CmdLine: PWideChar; var Count: Integer): PPWideChar;
  stdcall; external 'shell32.dll';

function Argument(Index: Integer): string;
var
  List, Item: PPWideChar;
  Count: Integer;
begin
  Result := '';
  List := CommandLineToArgvW(GetCommandLineW, Count);
  if List = nil then
    Exit;
  try
    if (Index >= 0) and (Index < Count) then
    begin
      Item := List;
      Inc(Item, Index);
      Result := string(UTF8Encode(UnicodeString(Item^)));
    end;
  finally
    LocalFree(HLOCAL(List));
  end;
end;
{$ELSE}
function Argument(Index: Integer): string;
begin
  Result := ParamStr(Index);
end;
{$IFEND}

end.
