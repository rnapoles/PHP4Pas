/// Reads the status and headers written by the prelude.
unit PhpExt.Web.Report;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Web.Response;

procedure ApplyWebReport(const FileName: string; Response: TPhpWebResponse);

implementation

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  {$IFNDEF FPC}System.NetEncoding{$ELSE}base64{$ENDIF};

function DecodeHeader(const Value: string): string;
begin
{$IFDEF FPC}
  Result := DecodeStringBase64(Value);
{$ELSE}
  Result := TNetEncoding.Base64.Decode(Value);
{$ENDIF}
end;

function HasHeader(Headers: TStrings; const Name: string): Boolean;
var
  I: Integer;
begin
  for I := 0 to Headers.Count - 1 do
    if SameText(Copy(Headers[I], 1, Length(Name) + 1), Name + ':') then
      Exit(True);
  Result := False;
end;

procedure ApplyWebReport(const FileName: string; Response: TPhpWebResponse);
var
  Lines: TStringList;
  I: Integer;
  Line, Header: string;
begin
  Lines := TStringList.Create;
  try
    Lines.LoadFromFile(FileName);
    for I := 0 to Lines.Count - 1 do
    begin
      Line := Lines[I];
      if Line = '' then
        Continue;
      case Line[1] of
        'S': Response.StatusCode := StrToIntDef(Copy(Line, 2, MaxInt), 200);
        'C': Response.HeadersCaptured := True;
        'H':
          begin
            Header := DecodeHeader(Copy(Line, 2, MaxInt));
            if (Pos(#13, Header) = 0) and (Pos(#10, Header) = 0) then
              Response.Headers.Add(Header);
          end;
      end;
    end;
  finally
    Lines.Free;
  end;
  if not HasHeader(Response.Headers, 'Content-Type') then
    Response.Headers.Add('Content-Type: text/html; charset=UTF-8');
end;

end.
