/// Reads and writes published properties through RTTI.
unit PhpExt.Components.ObjectAccess;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Core.Types;

/// True when Name is a published property that holds an object.
function IsObjectProperty(Instance: TPersistent; const Name: string): Boolean;
/// Enumerations and sets read as their names. nil objects read as null.
function ReadPublished(Instance: TPersistent; const Name: string): TPhpValue;
procedure WritePublished(Instance: TPersistent; const Name: string;
  const Value: TPhpValue);

implementation

uses
  {$IFNDEF FPC}System.TypInfo{$ELSE}TypInfo{$ENDIF},
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Embed.ScalarText, PhpExt.Embed.EmbedError;

function Info(Instance: TPersistent; const Name: string): PPropInfo;
begin
  Result := GetPropInfo(Instance, Name);
  if Result = nil then
    raise EPhpEmbed.CreateFmt('%s has no published property %s',
      [Instance.ClassName, Name]);
end;

function IsBoolean(Instance: TPersistent; const Name: string): Boolean;
begin
{$IFDEF FPC}
  Result := PropType(Instance, Name) = tkBool;
{$ELSE}
  Result := Info(Instance, Name).PropType^ = TypeInfo(Boolean);
{$ENDIF}
end;

function ToText(const Value: TPhpValue): string;
begin
{$IFDEF FPC}
  Result := string(AnsiString(ScalarToText(Value)));
{$ELSE}
  Result := UTF8ToString(ScalarToText(Value));
{$ENDIF}
end;

function Text(const Value: string): TPhpValue;
begin
  Result := TPhpValue.FromString(UTF8Encode(Value));
end;

function IsObjectProperty(Instance: TPersistent; const Name: string): Boolean;
begin
  Result := (GetPropInfo(Instance, Name) <> nil) and
    (PropType(Instance, Name) = tkClass) and (GetObjectProp(Instance, Name) <> nil);
end;

function ReadPublished(Instance: TPersistent; const Name: string): TPhpValue;
var
  Prop: PPropInfo;
begin
  Prop := Info(Instance, Name);
  if IsBoolean(Instance, Name) then
    Exit(TPhpValue.FromBool(GetOrdProp(Instance, Prop) <> 0));
  case PropType(Instance, Name) of
    tkInteger: Result := TPhpValue.FromInt(GetOrdProp(Instance, Prop));
    tkInt64{$IFDEF FPC}, tkQWord{$ENDIF}:
      Result := TPhpValue.FromInt(GetInt64Prop(Instance, Prop));
    tkFloat: Result := TPhpValue.FromFloat(GetFloatProp(Instance, Prop));
    tkEnumeration: Result := Text(GetEnumProp(Instance, Prop));
    tkSet: Result := Text(GetSetProp(Instance, Name));
    tkString, tkLString, tkWString, {$IFDEF FPC}tkAString,{$ENDIF}
    tkUString: Result := Text(GetStrProp(Instance, Prop));
    tkClass: Result := TPhpValue.Null;
  else
    raise EPhpEmbed.CreateFmt('Property %s cannot be read from PHP', [Name]);
  end;
end;

procedure WritePublished(Instance: TPersistent; const Name: string;
  const Value: TPhpValue);
var
  Prop: PPropInfo;
  Source: string;
begin
  Prop := Info(Instance, Name);
  if Prop.SetProc = nil then
    raise EPhpEmbed.CreateFmt('Property %s is read only', [Name]);
  Source := ToText(Value);
  if IsBoolean(Instance, Name) then
  begin
    SetOrdProp(Instance, Prop, Ord((Source <> '') and (Source <> '0') and
      not SameText(Source, 'false')));
    Exit;
  end;
  case PropType(Instance, Name) of
    tkInteger: SetOrdProp(Instance, Prop, StrToInt(Source));
    tkInt64{$IFDEF FPC}, tkQWord{$ENDIF}:
      SetInt64Prop(Instance, Prop, StrToInt64(Source));
    tkFloat:
      if Value.Kind = pvFloat then
        SetFloatProp(Instance, Prop, Value.Float)
      else
        SetFloatProp(Instance, Prop, StrToInt64(Source));
    tkEnumeration: SetEnumProp(Instance, Prop, Source);
    tkSet: SetSetProp(Instance, Name, Source);
    tkString, tkLString, tkWString, {$IFDEF FPC}tkAString,{$ENDIF}
    tkUString: SetStrProp(Instance, Prop, Source);
  else
    raise EPhpEmbed.CreateFmt('Property %s cannot be assigned from PHP', [Name]);
  end;
end;

end.
