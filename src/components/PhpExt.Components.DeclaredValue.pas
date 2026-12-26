/// Converts the text of a published default to its declared PHP type.
unit PhpExt.Components.DeclaredValue;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Types, PhpExt.Core.Signature;

/// False when Text does not fit Kind, or Kind has no textual form (array,
/// callable). An empty number is zero.
function TryTextToDeclared(Kind: TPhpType; const Text: string;
  out Value: TPhpValue): Boolean;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Embed.ScalarText;

function TryNumber(Kind: TPhpValueKind; const Text: string;
  out Value: TPhpValue): Boolean;
begin
  if Text = '' then
    Value := TextToScalar(Kind, '0')
  else
    Value := TextToScalar(Kind, UTF8Encode(Text));
  Result := Value.Kind = Kind;
end;

function TryTextToDeclared(Kind: TPhpType; const Text: string;
  out Value: TPhpValue): Boolean;
begin
  Result := True;
  Value := TPhpValue.Null;
  case Kind of
    ptString, ptMixed: Value := TPhpValue.FromString(UTF8Encode(Text));
    ptBool: Value := TPhpValue.FromBool((Text <> '') and (Text <> '0') and
      not SameText(Text, 'false'));
    ptInt: Result := TryNumber(pvInt, Text, Value);
    ptFloat: Result := TryNumber(pvFloat, Text, Value);
  else
    Result := False;
  end;
end;

end.
