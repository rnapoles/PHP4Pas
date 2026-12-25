/// The PHP functions behind the PasObject class.
unit PhpExt.Components.ObjectFunctions;

{$I ../PhpExt.inc}

{$IF DEFINED(PHP83) OR DEFINED(PHP84) OR DEFINED(PHP85) OR DEFINED(PHP86)}
  {$DEFINE PHPOBJECTS}
{$IFEND}

interface

{$IFDEF PHPOBJECTS}
uses
  PhpExt.Core.ModuleDefinition;

procedure AddObjectFunctions(Definition: TModuleDefinition);
{$ENDIF}

implementation

{$IFDEF PHPOBJECTS}
uses
  PhpExt.Core.Types, PhpExt.Core.Signature, PhpExt.Core.ArgumentList,
  PhpExt.Core.PhpArray, PhpExt.Components.ObjectCall;

type
  TObjectFunctions = class
  private
    function Run(Operation: TPhpObjectOperation; const Args: IArgumentList;
      const Values: array of TPhpValue): TPhpValue;
  public
    function Child(const Args: IArgumentList): TPhpValue;
    function Get(const Args: IArgumentList): TPhpValue;
    function Put(const Args: IArgumentList): TPhpValue;
    function Call(const Args: IArgumentList): TPhpValue;
  end;

var
  GFunctions: TObjectFunctions = nil;

function TObjectFunctions.Run(Operation: TPhpObjectOperation;
  const Args: IArgumentList; const Values: array of TPhpValue): TPhpValue;
var
  Access: TPhpObjectCall;
begin
  Access := TPhpObjectCall.Create(Operation, Args.AsInt(0),
    string(Args.AsString(1)), Values);
  try
    Result := Access.Run;
  finally
    Access.Free;
  end;
end;

function TObjectFunctions.Child(const Args: IArgumentList): TPhpValue;
begin
  Result := Run(ooChild, Args, []);
end;

function TObjectFunctions.Get(const Args: IArgumentList): TPhpValue;
begin
  Result := Run(ooGet, Args, []);
end;

function TObjectFunctions.Put(const Args: IArgumentList): TPhpValue;
begin
  Result := Run(ooSet, Args, [Args.Value(2)]);
end;

function TObjectFunctions.Call(const Args: IArgumentList): TPhpValue;
var
  List: IPhpArray;
  Values: array of TPhpValue;
  I: Integer;
begin
  List := Args.AsArray(2);
  SetLength(Values, List.Count);
  for I := 0 to High(Values) do
    Values[I] := List.Value(I);
  Result := Run(ooCall, Args, Values);
end;

procedure AddObjectFunctions(Definition: TModuleDefinition);
begin
  with Definition.Functions do
  begin
    AddEvent('pas_object_child', [Param('handle', ptInt), Param('name', ptString)],
      ptInt, GFunctions.Child);
    AddEvent('pas_object_get', [Param('handle', ptInt), Param('name', ptString)],
      ptMixed, GFunctions.Get);
    AddEvent('pas_object_set', [Param('handle', ptInt), Param('name', ptString),
      Param('value', ptMixed)], ptMixed, GFunctions.Put);
    AddEvent('pas_object_call', [Param('handle', ptInt), Param('name', ptString),
      Param('arguments', ptArray)], ptMixed, GFunctions.Call);
  end;
end;

initialization
  GFunctions := TObjectFunctions.Create;

finalization
  GFunctions.Free;
{$ENDIF}

end.
