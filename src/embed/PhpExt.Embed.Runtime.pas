/// Embedded PHP 8.1+ engine. One instance per process, used from one thread.
/// Each run is a fresh request, also after a fatal error.
unit PhpExt.Embed.Runtime;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Embed.Contracts, PhpExt.Embed.Loader;

const
  MaxOutputBytes = 32 * 1024 * 1024;

type
  TEmbeddedPhp = class(TInterfacedObject, IPhpRuntime)
  private
    FApi: TEmbedApi;
    FThread: {$IFDEF FPC}TThreadID{$ELSE}Cardinal{$ENDIF};
    FActive: Boolean;
  public
    constructor Create(const LibraryPath: string);
    destructor Destroy; override;
    function RunFile(const FileName: string): TPhpRunResult;
  end;

implementation

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  {$IFNDEF FPC}System.Math{$ELSE}Math{$ENDIF};

const
  { name, pretty_name, startup, shutdown, activate, deactivate, ub_write }
  UbWriteOffset = 6 * SizeOf(Pointer);
  FileHandleBytes = 512; { larger than sizeof(zend_file_handle) }

var
  GStarted: Boolean = False;
  GOutput: TMemoryStream = nil;

function CaptureOutput(Text: PAnsiChar; Len: NativeUInt): NativeUInt; cdecl;
var
  Room: Int64;
begin
  Result := Len; { always consume, otherwise PHP treats it as an abort }
  try
    Room := MaxOutputBytes - GOutput.Size;
    if Int64(Len) < Room then
      Room := Int64(Len);
    if Room > 0 then
      GOutput.WriteBuffer(Text^, Integer(Room));
  except
    { nothing may unwind into C; the output is truncated }
  end;
end;

function TakeOutput: RawByteString;
begin
  SetLength(Result, Integer(GOutput.Size));
  if GOutput.Size > 0 then
    Move(GOutput.Memory^, Result[1], Integer(GOutput.Size));
  GOutput.Clear;
end;

constructor TEmbeddedPhp.Create(const LibraryPath: string);
var
  Args: array[0..1] of PAnsiChar;
begin
  inherited Create;
  if GStarted then
    raise EPhpEmbed.Create('PHP can be started only once per process');
  LoadEmbedApi(LibraryPath, FApi);
  { Delphi and the LCL may unmask FPU exceptions that PHP does not expect }
  SetExceptionMask([exInvalidOp, exDenormalized, exZeroDivide,
    exOverflow, exUnderflow, exPrecision]);
  PPointer(PByte(FApi.Module) + UbWriteOffset)^ := @CaptureOutput;
  Args[0] := 'phpembed';
  Args[1] := nil;
  GStarted := True;
  if FApi.Init(1, @Args[0]) <> 0 then
    raise EPhpEmbed.Create('PHP failed to start');
  FThread := {$IFNDEF FPC}TThread.CurrentThread.ThreadID{$ELSE}GetCurrentThreadId{$ENDIF};
  FActive := True;
  GOutput.Clear;
end;

destructor TEmbeddedPhp.Destroy;
begin
  if FActive then
    FApi.Shutdown;
  inherited;
end;

function TEmbeddedPhp.RunFile(const FileName: string): TPhpRunResult;
var
  Handle: array[0..FileHandleBytes - 1] of Byte;
  Path: UTF8String;
begin
  if FThread <> {$IFNDEF FPC}TThread.CurrentThread.ThreadID{$ELSE}GetCurrentThreadId{$ENDIF} then
    raise EPhpEmbed.Create('PHP must be used from the thread that started it');
  if not FActive then
    raise EPhpEmbed.Create('PHP is not running');
  Path := UTF8Encode(FileName);
  FillChar(Handle, SizeOf(Handle), 0);
  GOutput.Clear;
  FApi.InitFileHandle(@Handle, PAnsiChar(Path));
  Result.Success := FApi.ExecuteScript(@Handle);
  FApi.DestroyFileHandle(@Handle);
  FApi.RequestShutdown(nil); { flushes buffers and runs destructors }
  Result.Output := TakeOutput;
  FActive := FApi.RequestStartup() = 0;
end;

initialization
  GOutput := TMemoryStream.Create;

finalization
  GOutput.Free;

end.
