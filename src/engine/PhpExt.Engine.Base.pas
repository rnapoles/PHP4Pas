/// What both in-process engines share: the host, file handles and lint.
unit PhpExt.Engine.Base;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Embed.Contracts, PhpExt.Engine.Host;

const
  FileHandleBytes = 512; { larger than sizeof(zend_file_handle) }

type
  TPhpEngineBase = class(TInterfacedObject, IPhpRuntime)
  private
    FHost: IPhpHost;
  protected
    property Host: IPhpHost read FHost;
  public
    constructor Create(const LibraryPath: string);
    function RunFile(const FileName: string): TPhpRunResult; virtual; abstract;
    /// Compiles without executing (php_lint_script).
    function CheckSyntax(const FileName: string): TPhpRunResult;
  end;

implementation

uses
  PhpExt.Engine.Api;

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

constructor TPhpEngineBase.Create(const LibraryPath: string);
begin
  inherited Create;
  FHost := AcquirePhpHost(LibraryPath);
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
