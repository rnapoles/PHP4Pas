/// Finds the variables that code mentions.
unit PhpExt.Components.VariableScanner;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Embed.Context;

/// Wants every $name, so that variables the script creates can be read.
procedure WantVariables(const Code: RawByteString; Context: TPhpRunContext);

implementation

uses
  PhpExt.Embed.Script;

procedure WantVariables(const Code: RawByteString; Context: TPhpRunContext);
var
  I, Start: Integer;
  Name: RawByteString;
begin
  I := 1;
  while (I <= Length(Code)) and (Length(Context.Wanted) < 1000) do
  begin
    if Code[I] <> '$' then
    begin
      Inc(I);
      Continue;
    end;
    Inc(I);
    Start := I;
    while (I <= Length(Code)) and (Code[I] in ['a'..'z', 'A'..'Z', '0'..'9', '_']) do
      Inc(I);
    Name := Copy(Code, Start, I - Start);
    if (Name <> '') and IsValidVariableName(string(Name)) then
      Context.Want(Name);
  end;
end;

end.
