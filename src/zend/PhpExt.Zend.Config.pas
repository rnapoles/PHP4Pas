/// Registers constants and INI settings, and reads settings back.
unit PhpExt.Zend.Config;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Constants, PhpExt.Core.IniRegistry, PhpExt.Core.Settings,
  PhpExt.Zend.Abi, PhpExt.Zend.Api;

type
  { layout of zend_ini_entry_def, equal for PHP 8.0 - 8.4 }
  TZendIniEntryDef = record
    Name: PAnsiChar;
    OnModify, Arg1, Arg2, Arg3: Pointer;
    Value: PAnsiChar;
    Displayer: Pointer;
    ValueLength: Cardinal;
    NameLength: Word;
    Modifiable: Byte;
  end;

  TZendIniTable = array of TZendIniEntryDef;

/// Zero terminated. The registry must outlive the table.
function BuildIniTable(Registry: TIniRegistry): TZendIniTable;
procedure RegisterConstants(const Api: TZendConfigApi; Registry: TConstantRegistry;
  ModuleNumber: Integer);
function CreateSettingsReader(const Api: TZendConfigApi): ISettingsReader;

implementation

uses
  PhpExt.Core.Types, PhpExt.Zend.Marshal;

const
  ConstPersistent = 1;
  IniAccessMask: array[TIniAccess] of Byte = (7, 4); { ZEND_INI_ALL, _SYSTEM }

type
  TSettingsReader = class(TInterfacedObject, ISettingsReader)
  private
    FApi: TZendConfigApi;
  public
    constructor Create(const Api: TZendConfigApi);
    function TryRead(const Name: RawByteString; out Value: RawByteString): Boolean;
  end;

function BuildIniTable(Registry: TIniRegistry): TZendIniTable;
var
  I: Integer;
begin
  SetLength(Result, Registry.Count + 1);
  FillChar(Result[0], Length(Result) * SizeOf(TZendIniEntryDef), 0);
  for I := 0 to Registry.Count - 1 do
  begin
    Result[I].Name := PAnsiChar(Registry[I].Name);
    Result[I].NameLength := Length(Registry[I].Name);
    Result[I].Value := PAnsiChar(Registry[I].DefaultValue);
    Result[I].ValueLength := Length(Registry[I].DefaultValue);
    Result[I].Modifiable := IniAccessMask[Registry[I].Access];
  end;
end;

procedure RegisterConstants(const Api: TZendConfigApi; Registry: TConstantRegistry;
  ModuleNumber: Integer);
var
  Item: TConstantDefinition;
  Name: PAnsiChar;
  Len: NativeUInt;
  I: Integer;
begin
  for I := 0 to Registry.Count - 1 do
  begin
    Item := Registry[I];
    Name := PAnsiChar(Item.Name);
    Len := Length(Item.Name);
    case Item.Value.Kind of
      pvBool: Api.BoolConstant(Name, Len, Item.Value.Int <> 0, ConstPersistent, ModuleNumber);
      pvInt: Api.LongConstant(Name, Len, Item.Value.Int, ConstPersistent, ModuleNumber);
      pvFloat: Api.DoubleConstant(Name, Len, Item.Value.Float, ConstPersistent, ModuleNumber);
      pvString: Api.StringConstant(Name, Len, PAnsiChar(Item.Value.Str),
        Length(Item.Value.Str), ConstPersistent, ModuleNumber);
    end;
  end;
end;

constructor TSettingsReader.Create(const Api: TZendConfigApi);
begin
  inherited Create;
  FApi := Api;
end;

function TSettingsReader.TryRead(const Name: RawByteString;
  out Value: RawByteString): Boolean;
var
  Text: PAnsiChar;
begin
  Value := '';
  Text := FApi.IniString(PAnsiChar(Name), Length(Name), 0);
  Result := Text <> nil;
  if Result then
    Value := RawByteString(AnsiString(Text));
end;

function CreateSettingsReader(const Api: TZendConfigApi): ISettingsReader;
begin
  Result := TSettingsReader.Create(Api);
end;

end.
