/// Constants and INI settings of the sample extension.
unit Sample.Configuration;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Constants, PhpExt.Core.IniRegistry;

const
  SettingGreeting = 'pas_sample.greeting';
  SettingMaxName = 'pas_sample.max_name';
  DefaultGreeting = 'Hello';
  DefaultMaxName = '256';

procedure DefineSampleConstants(Constants: TConstantRegistry);
procedure DefineSampleSettings(Settings: TIniRegistry);

implementation

uses
  PhpExt.Core.Types;

procedure DefineSampleConstants(Constants: TConstantRegistry);
begin
  Constants.Add('PAS_VERSION', TPhpValue.FromString('1.0.0'));
  Constants.Add('PAS_MAX_TERMS', TPhpValue.FromInt(93));
  Constants.Add('PAS_GOLDEN_RATIO', TPhpValue.FromFloat(1.6180339887498949));
  Constants.Add('PAS_NATIVE', TPhpValue.FromBool(True));
end;

procedure DefineSampleSettings(Settings: TIniRegistry);
begin
  Settings.Add(SettingGreeting, DefaultGreeting, iaAnywhere);
  Settings.Add(SettingMaxName, DefaultMaxName, iaSystem);
end;

end.
