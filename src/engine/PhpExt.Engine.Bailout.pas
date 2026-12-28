/// Equivalents of zend_try, zend_first_try, zend_catch, zend_end_try and
/// zend_bailout. PHP reports fatal errors with longjmp, which these catch.
unit PhpExt.Engine.Bailout;

{$I ../PhpExt.inc}

{ setjmp returns twice: keep every variable in memory }
{$O-}

interface

uses
  PhpExt.Engine.Api;

type
  /// Runs under protection. It may only call C code: a longjmp skips Pascal
  /// cleanup, so no exceptions, try blocks or managed types.
  TZendProc = procedure(Data: Pointer);

  TZendFrame = record
    Buffer: array[0..527] of Byte; { larger than jmp_buf, aligned inside }
    Previous: Pointer;
    Bailed: Boolean;
  end;

/// Must be called once before the other functions. BailoutSlot is &EG(bailout).
procedure zend_bind(const Api: TZendApi; BailoutSlot: PPointer);

/// Runs Body; returns False if it bailed out. The previous bailout target is
/// restored before returning, as zend_catch and zend_end_try do in C.
function zend_try(out Frame: TZendFrame; Body: TZendProc; Data: Pointer): Boolean;
/// Like zend_try, but hides any outer target while Body runs and after it.
function zend_first_try(out Frame: TZendFrame; Body: TZendProc; Data: Pointer): Boolean;
/// True when the protected body bailed out.
function zend_catch(const Frame: TZendFrame): Boolean;
procedure zend_end_try(var Frame: TZendFrame);
/// Jumps to the innermost active target. Never returns.
procedure zend_bailout;

implementation

uses
  PhpExt.Embed.EmbedError;

var
  GApi: TZendApi;
  GSlot: PPointer = nil;

procedure zend_bind(const Api: TZendApi; BailoutSlot: PPointer);
begin
  GApi := Api;
  GSlot := BailoutSlot;
end;

{ The frame that calls setjmp stays alive while Body runs. }
procedure Protect(var Frame: TZendFrame; Target: Pointer; Body: TZendProc;
  Data: Pointer);
begin
  if GApi.SetJmp(Target, 0) = 0 then
  begin
    GSlot^ := Target;
    Body(Data);
  end
  else
    Frame.Bailed := True;
  GSlot^ := Frame.Previous;
end;

function zend_try(out Frame: TZendFrame; Body: TZendProc; Data: Pointer): Boolean;
var
  Target: Pointer;
begin
  if GSlot = nil then
    raise EPhpEmbed.Create('zend_bind has not been called');
{$IFDEF FPC}{$HINTS OFF}{$ENDIF} { pointer arithmetic is intended here }
  Target := Pointer((NativeUInt(@Frame.Buffer) + 15) and not NativeUInt(15));
{$IFDEF FPC}{$HINTS ON}{$ENDIF}
  Frame.Previous := GSlot^;
  Frame.Bailed := False;
  Protect(Frame, Target, Body, Data);
  Result := not Frame.Bailed;
end;

function zend_first_try(out Frame: TZendFrame; Body: TZendProc; Data: Pointer): Boolean;
var
  Outer: Pointer;
begin
  if GSlot = nil then
    raise EPhpEmbed.Create('zend_bind has not been called');
  Outer := GSlot^;
  GSlot^ := nil;
  Result := zend_try(Frame, Body, Data);
  GSlot^ := Outer;
end;

function zend_catch(const Frame: TZendFrame): Boolean;
begin
  Result := Frame.Bailed;
end;

procedure zend_end_try(var Frame: TZendFrame);
begin
  Frame.Previous := nil;
  Frame.Bailed := False;
end;

procedure zend_bailout;
begin
  { without a target PHP would terminate the process }
  if (GSlot = nil) or (GSlot^ = nil) then
    raise EPhpEmbed.Create('zend_bailout outside zend_try');
  GApi.Bailout('PhpExt.Engine.Bailout', 0);
end;

end.
