/// One php.ini setting of a module.
unit PhpExt.Components.PHPIniEntry;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Core.IniRegistry;

type
  TPHPIniEntry = class(TCollectionItem)
  private
    FName, FDefaultValue: string;
    FAccess: TIniAccess;
  protected
    function GetDisplayName: string; override;
  public
    procedure Assign(Source: TPersistent); override;
  published
    /// Must start with "<ModuleName>.".
    property Name: string read FName write FName;
    property DefaultValue: string read FDefaultValue write FDefaultValue;
    /// iaAnywhere also allows ini_set().
    property Access: TIniAccess read FAccess write FAccess default iaAnywhere;
  end;

implementation

procedure TPHPIniEntry.Assign(Source: TPersistent);
begin
  if Source is TPHPIniEntry then
  begin
    FName := TPHPIniEntry(Source).FName;
    FDefaultValue := TPHPIniEntry(Source).FDefaultValue;
    FAccess := TPHPIniEntry(Source).FAccess;
  end
  else
    inherited;
end;

function TPHPIniEntry.GetDisplayName: string;
begin
  Result := FName;
  if Result = '' then
    Result := inherited GetDisplayName;
end;

end.
