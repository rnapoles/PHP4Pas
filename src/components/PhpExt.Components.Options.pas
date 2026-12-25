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

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Components.Settings;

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
