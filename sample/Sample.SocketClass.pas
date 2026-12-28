/// class PasSocket: a TCP client connection with timeouts.
unit Sample.SocketClass;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types,
  PhpExt.Core.ClassRegistry;

procedure DefineSocket(Classes: TClassRegistry);

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  {$IFNDEF FPC}System.Net.Socket{$ELSE}ssockets{$ENDIF},
  PhpExt.Core.Signature,
  PhpExt.Core.ExtensionError, PhpExt.Core.ArgumentError, PhpExt.Core.ArgumentList, PhpExt.Core.PhpObject, PhpExt.Core.ClassDefinition;

const
  TimeoutMs = 5000;
  MaxReadBytes = 65536;

type
  TClientSocket = class
  private
    FSocket: {$IFDEF FPC}TInetSocket{$ELSE}TSocket{$ENDIF};
  public
    constructor Create(const Host: string; Port: Word);
    destructor Destroy; override;
    procedure Send(const Data: RawByteString);
    function Receive(MaxBytes: Integer): RawByteString;
  end;

constructor TClientSocket.Create(const Host: string; Port: Word);
begin
  inherited Create;
  try
{$IFDEF FPC}
    FSocket := TInetSocket.Create(Host, Port, TimeoutMs);
    FSocket.IOTimeout := TimeoutMs;
{$ELSE}
    FSocket := TSocket.Create(TSocketType.TCP);
    FSocket.Connect(TNetEndpoint.Create(TIPAddress.LookupName(Host), Port));
    FSocket.ReceiveTimeout := TimeoutMs;
    FSocket.SendTimeout := TimeoutMs;
{$ENDIF}
  except
    on Exception do
      raise EPhpExtension.Create('Cannot connect');
  end;
end;

destructor TClientSocket.Destroy;
begin
  FSocket.Free;
  inherited;
end;

procedure TClientSocket.Send(const Data: RawByteString);
var
  Done, Step: Integer;
begin
  Done := 0;
  while Done < Length(Data) do
  begin
    Step := {$IFDEF FPC}FSocket.Write(Data[Done + 1], Length(Data) - Done)
      {$ELSE}FSocket.Send(Data[Done + 1], Length(Data) - Done){$ENDIF};
    if Step <= 0 then
      raise EPhpExtension.Create('Send failed');
    Inc(Done, Step);
  end;
end;

function TClientSocket.Receive(MaxBytes: Integer): RawByteString;
var
  Got: Integer;
begin
  Result := '';
  SetLength(Result, MaxBytes);
  Got := {$IFDEF FPC}FSocket.Read(Result[1], MaxBytes)
    {$ELSE}FSocket.Receive(Result[1], MaxBytes){$ENDIF};
  if Got < 0 then
    raise EPhpExtension.Create('Receive failed or timed out');
  SetLength(Result, Got);
end;

function SocketOf(const Self: IPhpObject): TClientSocket;
var
  Instance: TObject;
begin
  Instance := Self.Native;
  if not (Instance is TClientSocket) then
    raise EPhpExtension.Create('Unexpected native object');
  Result := TClientSocket(Instance);
end;

function Construct(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
var
  Port: Int64;
begin
  Port := Args.AsInt(1);
  if (Port < 1) or (Port > 65535) then
    raise EPhpArgument.Create('Port is out of range');
  Self.AttachNative(TClientSocket.Create(string(Args.AsString(0)), Word(Port)));
  Result := TPhpValue.Null;
end;

function Write(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
begin
  SocketOf(Self).Send(Args.AsString(0));
  Result := TPhpValue.FromInt(Length(Args.AsString(0)));
end;

function Read(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
var
  Count: Int64;
begin
  Count := Args.AsInt(0);
  if (Count < 1) or (Count > MaxReadBytes) then
    raise EPhpArgument.Create('Length must be between 1 and 65536');
  Result := TPhpValue.FromString(SocketOf(Self).Receive(Integer(Count)));
end;

function Close(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
begin
  Self.ReleaseNative;
  Result := TPhpValue.Null;
end;

procedure DefineSocket(Classes: TClassRegistry);
var
  Item: TClassDefinition;
begin
  Item := Classes.Add('PasSocket');
  Item.EnableNative;
  Item.AddMethod('__construct', [Param('host', ptString), Param('port', ptInt)],
    ptNone, Construct);
  Item.AddMethod('write', [Param('data', ptString)], ptInt, Write);
  Item.AddMethod('read', [Param('length', ptInt)], ptString, Read);
  Item.AddMethod('close', [], ptVoid, Close);
end;

end.
