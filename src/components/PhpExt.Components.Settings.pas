/// name=value php.ini settings.
unit PhpExt.Components.Settings;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Context;

procedure AddSetting(var List: TPhpNamedList; const Name, Value: string);
/// Appends name=value lines, without surrounding quotes around the values.
procedure AddSettingLines(var List: TPhpNamedList; Lines: TStrings);
/// The php.ini lines of a list, with values quoted where needed.
procedure SettingsToLines(const List: TPhpNamedList; Lines: TStrings);

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.Types, PhpExt.Embed.EmbedError;

procedure AddSetting(var List: TPhpNamedList; const Name, Value: string);
begin
  if (Name = '') or (Pos('=', Name) > 0) or
     (Pos(#10, Name + Value) > 0) or (Pos(#13, Name + Value) > 0) or
     (Pos(#0, Name + Value) > 0) then
    raise EPhpEmbed.Create('A setting must be one name=value line');
  AddNamed(List, UTF8Encode(Name), TPhpValue.FromString(UTF8Encode(Value)));
end;

procedure AddSettingLines(var List: TPhpNamedList; Lines: TStrings);
var
  I, Split: Integer;
  Line, Value: string;
begin
  for I := 0 to Lines.Count - 1 do
  begin
    Line := Lines[I];
    if Line = '' then
      Continue;
    Split := Pos('=', Line);
    if Split < 2 then
      raise EPhpEmbed.Create('A setting must be one name=value line');
    Value := Trim(Copy(Line, Split + 1, MaxInt));
    if (Length(Value) > 1) and (Value[1] = '"') and (Value[Length(Value)] = '"') then
      Value := Copy(Value, 2, Length(Value) - 2);
    AddSetting(List, Trim(Copy(Line, 1, Split - 1)), Value);
  end;
end;

procedure SettingsToLines(const List: TPhpNamedList; Lines: TStrings);
var
  I: Integer;
  Name, Value: string;
begin
  for I := 0 to High(List) do
  begin
    Name := string(List[I].Name);
  {$IFDEF FPC}
    Value := string(AnsiString(List[I].Value.Str));
  {$ELSE}
    Value := UTF8ToString(List[I].Value.Str);
  {$ENDIF}
    { paths may hold characters that end an unquoted ini value }
    if ((Name = 'error_log') or (Name = 'include_path') or
        (Name = 'upload_tmp_dir')) and (Pos('"', Value) = 0) then
      Value := '"' + Value + '"';
    Lines.Add(Name + '=' + Value);
  end;
end;

end.
