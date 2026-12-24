/// class PasFile: a file closed when the PHP object is destroyed.
unit Sample.FileClass;

{$I ../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types,
  PhpExt.Core.ClassRegistry;

procedure DefineFile(Classes: TClassRegistry);

implementation

uses
  PhpExt.Core.Signature, Sample.LineFile,
  PhpExt.Core.ExtensionError, PhpExt.Core.PhpCallable, PhpExt.Core.ArgumentList, PhpExt.Core.PhpObject, PhpExt.Core.ClassDefinition;

function FileOf(const Self: IPhpObject): TLineFile;
var
  Instance: TObject;
begin
  Instance := Self.Native;
  if not (Instance is TLineFile) then
    raise EPhpExtension.Create('Unexpected native object');
  Result := TLineFile(Instance);
end;

function Construct(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
var
  Path: RawByteString;
begin
  Path := Args.AsString(0);
  Self.CheckFileAccess(Path);
  Self.AttachNative(TLineFile.Create(
    {$IFDEF FPC}string(Path){$ELSE}UTF8ToString(Path){$ENDIF}, Args.AsString(1)));
  Result := TPhpValue.Null;
end;

function ReadLine(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
var
  Line: RawByteString;
begin
  if FileOf(Self).ReadLine(Line) then
    Result := TPhpValue.FromString(Line)
  else
    Result := TPhpValue.Null;
end;

function Write(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
var
  Data: RawByteString;
begin
  Data := Args.AsString(0);
  FileOf(Self).Write(Data);
  Result := TPhpValue.FromInt(Length(Data));
end;

{ Stops when the callback returns false or closes the file. }
function EachLine(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
var
  Source: TLineFile;
  Callback: IPhpCallable;
  Line: RawByteString;
  Answer: TPhpValue;
  Count: Int64;
begin
  Source := FileOf(Self);
  Callback := Args.AsCallable(0);
  Count := 0;
  while Self.HasNative and Source.ReadLine(Line) do
  begin
    Inc(Count);
    Answer := Callback.Call([TPhpValue.FromString(Line)]);
    if (Answer.Kind = pvBool) and (Answer.Int = 0) then
      Break;
  end;
  Result := TPhpValue.FromInt(Count);
end;

function Close(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
begin
  Self.ReleaseNative;
  Result := TPhpValue.Null;
end;

procedure DefineFile(Classes: TClassRegistry);
var
  Item: TClassDefinition;
begin
  Item := Classes.Add('PasFile');
  Item.EnableNative;
  Item.AddMethod('__construct', [Param('path', ptString),
    Param('mode', ptString).WithDefault(TPhpValue.FromString('r'))], ptNone, Construct);
  Item.AddMethod('readLine', [], ptString, ReadLine, True);
  Item.AddMethod('write', [Param('data', ptString)], ptInt, Write);
  Item.AddMethod('eachLine', [Param('callback', ptCallable)], ptInt, EachLine);
  Item.AddMethod('close', [], ptVoid, Close);
end;

end.
