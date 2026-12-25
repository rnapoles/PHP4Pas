/// What both in-process engines share: the host, file handles and lint.
unit PhpExt.Engine.Base;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.Contracts, PhpExt.Engine.Host, PhpExt.Embed.Context, PhpExt.Embed.ContextRuntime,
  PhpExt.Embed.PhpRuntime, PhpExt.Engine.PhpHost, PhpExt.Embed.HostModule;

const
  FileHandleBytes = 512; { larger than sizeof(zend_file_handle) }

type
  TPhpEngineBase = class(TInterfacedObject, IPhpRuntime, IPhpContextRuntime)
  private
    FHost: IPhpHost;
  protected
    FContext: TPhpRunContext; { of the run in progress }
    property Host: IPhpHost read FHost;
  public
    /// Settings holds name=value php.ini lines; nil means none.
    /// Module adds application functions; see THostExtension.
    constructor Create(const LibraryPath: string; Settings: TStrings = nil;
      const Module: IPhpHostModule = nil; const IniPath: string = '');
    function NativeValues: Boolean;
    function RunFileWith(const FileName: string;
      Context: TPhpRunContext): TPhpRunResult;
    function RunFile(const FileName: string): TPhpRunResult; virtual; abstract;
    /// Compiles without executing (php_lint_script).
    function CheckSyntax(const FileName: string): TPhpRunResult;
  end;

implementation

uses
  PhpExt.Engine.Api,
  PhpExt.Embed.EmbedError;

type
  TLintCall = record
    Api: TZendApi;
    FileName: PAnsiChar;
    Passed: Boolean;
    Handle: array[0..FileHandleBytes - 1] of Byte;
  end;
  PLintCall = ^TLintCall;

procedure Lint(Data: Pointer);
var
  Call: PLintCall;
begin
  Call := Data;
  Call.Api.InitFileHandle(@Call.Handle, Call.FileName);
  Call.Passed := Call.Api.LintScript(@Call.Handle) = 0;
end;

procedure CloseLint(Data: Pointer);
begin
  PLintCall(Data).Api.DestroyFileHandle(@PLintCall(Data).Handle);
end;

function ToIniText(Settings: TStrings): RawByteString;
var
  I: Integer;
  Line: string;
begin
  Result := '';
  if Settings = nil then
    Exit;
  for I := 0 to Settings.Count - 1 do
  begin
    Line := Settings[I];
    if Line = '' then
      Continue;
    if (Pos(#10, Line) > 0) or (Pos(#13, Line) > 0) or (Pos(#0, Line) > 0) or
       (Pos('=', Line) < 2) then
      raise EPhpEmbed.Create('A setting must be one name=value line');
    Result := Result + UTF8Encode(Line) + #10;
  end;
end;

constructor TPhpEngineBase.Create(const LibraryPath: string; Settings: TStrings;
  const Module: IPhpHostModule; const IniPath: string);
begin
  inherited Create;
  FHost := AcquirePhpHost(LibraryPath, ToIniText(Settings), Module, IniPath);
end;

function TPhpEngineBase.NativeValues: Boolean;
begin
  Result := True;
end;

function TPhpEngineBase.RunFileWith(const FileName: string;
  Context: TPhpRunContext): TPhpRunResult;
begin
  FContext := Context;
  try
    Result := RunFile(FileName);
  finally
    FContext := nil;
  end;
  if (Context <> nil) and (Context.Failure <> '') then
    raise EPhpEmbed.Create(Context.Failure);
end;

function TPhpEngineBase.CheckSyntax(const FileName: string): TPhpRunResult;
var
  Call: TLintCall;
  Path: UTF8String;
begin
  Path := UTF8Encode(FileName);
  FillChar(Call.Handle, SizeOf(Call.Handle), 0);
  Call.Api := FHost.Api;
  Call.FileName := PAnsiChar(Path);
  Call.Passed := False;
  Result := FHost.Run(Lint, CloseLint, @Call);
  Result.Success := Call.Passed;
end;

end.
