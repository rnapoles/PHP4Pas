/// Stops a PHP fatal error (longjmp) from jumping over Pascal frames. The jump is
/// caught around the engine call and resumed once Pascal cleanup has run.
unit PhpExt.Zend.Guard;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Zend.NativeApi;

type
  /// May only call C code: no exceptions, try blocks or managed types.
  TGuardedProc = procedure(Data: Pointer);

procedure ConfigureGuard(const Api: TZendNativeApi);
/// Returns False when Body bailed out; ResumeBailout must then be called.
function RunGuarded(Body: TGuardedProc; Data: Pointer): Boolean;
function BailoutPending: Boolean;

/// Identifies the running request of this thread. Zvals, objects and resources
/// captured under another id point to memory PHP has already released.
function CurrentRequest: NativeUInt;
/// Called once at request shutdown.
procedure EndRequest;
/// Never returns. Call only with no live managed data.
procedure ResumeBailout;

implementation

uses
  PhpExt.Zend.Abi;

type
  TFrame = record
    Buffer: array[0..527] of Byte; { larger than jmp_buf, aligned inside }
    Previous: Pointer;
    Bailed: Boolean;
  end;

var
  GApi: TZendNativeApi;

threadvar
  GPending: Boolean;
  GRequest: NativeUInt;

procedure ConfigureGuard(const Api: TZendNativeApi);
begin
  GApi := Api;
end;

function BailoutSlot: PPointer;
var
  Globals: PByte;
begin
{$IFDEF PHPZTS}
  { fast globals are stored inline in the thread's block }
  Globals := PByte(GApi.TsrmGetCache()) + GApi.ExecutorGlobalsOffset^;
{$ELSE}
  Globals := GApi.ExecutorGlobals;
{$ENDIF}
  Result := PPointer(Globals + ExecutorBailoutOffset);
end;

{ the frame that calls setjmp stays alive while Body runs }
procedure Protect(var Frame: TFrame; Slot: PPointer; Target: Pointer;
  Body: TGuardedProc; Data: Pointer);
begin
  if GApi.SetJmp(Target, 0) = 0 then
  begin
    Slot^ := Target;
    Body(Data);
  end
  else
    Frame.Bailed := True;
  Slot^ := Frame.Previous;
end;

function RunGuarded(Body: TGuardedProc; Data: Pointer): Boolean;
var
  Frame: TFrame;
  Slot: PPointer;
begin
  Slot := BailoutSlot;
  Frame.Previous := Slot^;
  Frame.Bailed := False;
{$IFDEF FPC}{$HINTS OFF}{$ENDIF} { pointer alignment is intended }
  Protect(Frame, Slot,
{$IFDEF FPC}{$HINTS OFF}{$ENDIF} { pointer arithmetic is intended here }
    Pointer((NativeUInt(@Frame.Buffer) + 15) and not NativeUInt(15)), Body, Data);
{$IFDEF FPC}{$HINTS ON}{$ENDIF}
{$IFDEF FPC}{$HINTS ON}{$ENDIF}
  Result := not Frame.Bailed;
  if not Result then
    GPending := True;
end;

function CurrentRequest: NativeUInt;
begin
  Result := GRequest;
end;

procedure EndRequest;
begin
  Inc(GRequest);
end;

function BailoutPending: Boolean;
begin
  Result := GPending;
end;

procedure ResumeBailout;
begin
  GPending := False;
  GApi.Bailout('PhpExt.Zend.Guard', 0);
end;

end.
