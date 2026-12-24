/// php.ini settings as properties. They override the values of the .ini file.
unit PhpExt.Components.Options;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Context;

const
  ErrorReportingUnset = MaxInt;

type
  TPhpSwitch = (psDefault, psOff, psOn);

  { Empty strings, -1 times, psDefault and ErrorReportingUnset change nothing. }
  TPhpOptions = class(TPersistent)
  private
    FMemoryLimit, FErrorLog, FTimeZone, FDefaultCharset, FIncludePath,
    FPostMaxSize, FUploadMaxFilesize, FUploadTmpDir: string;
    FMaxExecutionTime, FSocketTimeout, FErrorReporting: Integer;
    FDisplayErrors, FLogErrors: TPhpSwitch;
    FDebug: Boolean;
    FCustom: TStrings;
    procedure SetCustom(Value: TStrings);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
    /// Appends the settings; later entries win.
    procedure Collect(var List: TPhpNamedList);
  published
    property MemoryLimit: string read FMemoryLimit write FMemoryLimit;
    property MaxExecutionTime: Integer read FMaxExecutionTime
      write FMaxExecutionTime default -1;
    property DefaultSocketTimeout: Integer read FSocketTimeout
      write FSocketTimeout default -1;
    /// Numeric mask, e.g. -1 for everything.
    property ErrorReporting: Integer read FErrorReporting write FErrorReporting
      default ErrorReportingUnset;
    /// All errors, displayed, including startup errors.
    property Debug: Boolean read FDebug write FDebug default False;
    property DisplayErrors: TPhpSwitch read FDisplayErrors write FDisplayErrors
      default psDefault;
    property LogErrors: TPhpSwitch read FLogErrors write FLogErrors
      default psDefault;
    property ErrorLog: string read FErrorLog write FErrorLog;
    property TimeZone: string read FTimeZone write FTimeZone;
    property DefaultCharset: string read FDefaultCharset write FDefaultCharset;
    property IncludePath: string read FIncludePath write FIncludePath;
    property PostMaxSize: string read FPostMaxSize write FPostMaxSize;
    property UploadMaxFilesize: string read FUploadMaxFilesize
      write FUploadMaxFilesize;
    property UploadTmpDir: string read FUploadTmpDir write FUploadTmpDir;
    /// name=value lines for every other setting.
    property Custom: TStrings read FCustom write SetCustom;
  end;

procedure AddSetting(var List: TPhpNamedList; const Name, Value: string);
/// Appends name=value lines, without surrounding quotes around the values.
procedure AddSettingLines(var List: TPhpNamedList; Lines: TStrings);
/// The php.ini lines of a list, with values quoted where needed.
procedure SettingsToLines(const List: TPhpNamedList; Lines: TStrings);

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Embed.EmbedError;

procedure AddSetting(var List: TPhpNamedList; const Name, Value: string);
begin
  if (Name = '') or (Pos('=', Name) > 0) or
     (Pos(#10, Name + Value) > 0) or (Pos(#13, Name + Value) > 0) or
     (Pos(#0, Name + Value) > 0) then
    raise EPhpEmbed.Create('A setting must be one name=value line');
  AddNamed(List, UTF8Encode(Name), skString, UTF8Encode(Value));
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
    Value := string(AnsiString(List[I].Text));
  {$ELSE}
    Value := UTF8ToString(List[I].Text);
  {$ENDIF}
    { paths may hold characters that end an unquoted ini value }
    if ((Name = 'error_log') or (Name = 'include_path') or
        (Name = 'upload_tmp_dir')) and (Pos('"', Value) = 0) then
      Value := '"' + Value + '"';
    Lines.Add(Name + '=' + Value);
  end;
end;

constructor TPhpOptions.Create;
begin
  inherited Create;
  FCustom := TStringList.Create;
  FMaxExecutionTime := -1;
  FSocketTimeout := -1;
  FErrorReporting := ErrorReportingUnset;
end;

destructor TPhpOptions.Destroy;
begin
  FCustom.Free;
  inherited;
end;

procedure TPhpOptions.SetCustom(Value: TStrings);
begin
  FCustom.Assign(Value);
end;

procedure TPhpOptions.Assign(Source: TPersistent);
var
  Other: TPhpOptions;
begin
  if not (Source is TPhpOptions) then
  begin
    inherited;
    Exit;
  end;
  Other := TPhpOptions(Source);
  FMemoryLimit := Other.FMemoryLimit;
  FMaxExecutionTime := Other.FMaxExecutionTime;
  FSocketTimeout := Other.FSocketTimeout;
  FErrorReporting := Other.FErrorReporting;
  FDebug := Other.FDebug;
  FDisplayErrors := Other.FDisplayErrors;
  FLogErrors := Other.FLogErrors;
  FErrorLog := Other.FErrorLog;
  FTimeZone := Other.FTimeZone;
  FDefaultCharset := Other.FDefaultCharset;
  FIncludePath := Other.FIncludePath;
  FPostMaxSize := Other.FPostMaxSize;
  FUploadMaxFilesize := Other.FUploadMaxFilesize;
  FUploadTmpDir := Other.FUploadTmpDir;
  FCustom.Assign(Other.FCustom);
end;

procedure TPhpOptions.Collect(var List: TPhpNamedList);

  procedure Text(const Name, Value: string);
  begin
    if Value <> '' then
      AddSetting(List, Name, Value);
  end;

  procedure Switch(const Name: string; Value: TPhpSwitch);
  begin
    if Value <> psDefault then
      AddSetting(List, Name, IntToStr(Ord(Value = psOn)));
  end;

begin
  if FDebug then
  begin
    AddSetting(List, 'error_reporting', '-1');
    AddSetting(List, 'display_errors', '1');
    AddSetting(List, 'display_startup_errors', '1');
  end;
  if FErrorReporting <> ErrorReportingUnset then
    AddSetting(List, 'error_reporting', IntToStr(FErrorReporting));
  Switch('display_errors', FDisplayErrors);
  Switch('log_errors', FLogErrors);
  Text('error_log', FErrorLog);
  Text('memory_limit', FMemoryLimit);
  if FMaxExecutionTime >= 0 then
    AddSetting(List, 'max_execution_time', IntToStr(FMaxExecutionTime));
  if FSocketTimeout >= 0 then
    AddSetting(List, 'default_socket_timeout', IntToStr(FSocketTimeout));
  Text('date.timezone', FTimeZone);
  Text('default_charset', FDefaultCharset);
  Text('include_path', FIncludePath);
  Text('post_max_size', FPostMaxSize);
  Text('upload_max_filesize', FUploadMaxFilesize);
  Text('upload_tmp_dir', FUploadTmpDir);
  AddSettingLines(List, FCustom);
end;

end.
