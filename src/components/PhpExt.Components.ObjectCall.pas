/// One access of a script to an object, run on the main thread.
unit PhpExt.Components.ObjectCall;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Types;

type
  TPhpObjectOperation = (ooChild, ooGet, ooSet, ooCall);

  TPhpObjectCall = class
  private
    FOperation: TPhpObjectOperation;
    FHandle: Integer;
    FName: string;
    FArgs: array of TPhpValue;
    FResult: TPhpValue;
    procedure Perform;
  public
    constructor Create(Operation: TPhpObjectOperation; Handle: Integer;
      const Name: string; const Args: array of TPhpValue);
    /// Safe from the PHP thread; exceptions reach the caller.
    function Run: TPhpValue;
  end;

/// True while a script is using an object; scripts cannot run then.
function InPhpObjectCall: Boolean;

implementation

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Embed.EmbedError, PhpExt.Components.ObjectTable,
  PhpExt.Components.ObjectAccess, PhpExt.Components.ObjectMethods;

var
  GDepth: Integer = 0;

function InPhpObjectCall: Boolean;
begin
  Result := GDepth > 0;
end;

constructor TPhpObjectCall.Create(Operation: TPhpObjectOperation; Handle: Integer;
  const Name: string; const Args: array of TPhpValue);
var
  I: Integer;
begin
  inherited Create;
  FOperation := Operation;
  FHandle := Handle;
  FName := Name;
  SetLength(FArgs, Length(Args));
  for I := 0 to High(Args) do
    FArgs[I] := Args[I];
end;

procedure TPhpObjectCall.Perform;
var
  Instance: TPersistent;
  Method: TPhpObjectMethod;
begin
  Inc(GDepth);
  try
    Instance := PhpObjects.Resolve(FHandle);
    FResult := TPhpValue.Null;
    case FOperation of
      ooChild:
        if IsObjectProperty(Instance, FName) then
          FResult := TPhpValue.FromInt(PhpObjects.Child(FHandle, FName))
        else
          FResult := TPhpValue.FromInt(0);
      ooGet: FResult := ReadPublished(Instance, FName);
      ooSet: WritePublished(Instance, FName, FArgs[0]);
      ooCall:
        begin
          Method := FindPhpMethod(Instance, FName);
          if not Assigned(Method) then
            raise EPhpEmbed.CreateFmt('%s has no registered method %s',
              [Instance.ClassName, FName]);
          FResult := Method(Instance, FArgs);
        end;
    end;
  finally
    Dec(GDepth);
  end;
end;

function TPhpObjectCall.Run: TPhpValue;
begin
  { waiting callers pump CheckSynchronize, see PhpExt.Thread.Call }
  TThread.Synchronize(nil, Perform);
  Result := FResult;
end;

end.
