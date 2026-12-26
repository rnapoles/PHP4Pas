/// The parameters of a TPHPFunction.
unit PhpExt.Components.FunctionParams;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.FunctionParam;

type
  TFunctionParams = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TFunctionParam;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TFunctionParam;
    /// An independent copy with the same owner. The caller frees it.
    function Clone: TFunctionParams;
    function ParamByName(const AName: string): TFunctionParam;
    property Items[Index: Integer]: TFunctionParam read GetItem; default;
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};

constructor TFunctionParams.Create(AOwner: TPersistent);
begin
  inherited Create(AOwner, TFunctionParam);
end;

function TFunctionParams.Add: TFunctionParam;
begin
  Result := TFunctionParam(inherited Add);
end;

function TFunctionParams.Clone: TFunctionParams;
begin
  Result := TFunctionParams.Create(Owner);
  try
    Result.Assign(Self);
  except
    Result.Free;
    raise;
  end;
end;

function TFunctionParams.GetItem(Index: Integer): TFunctionParam;
begin
  Result := TFunctionParam(inherited GetItem(Index));
end;

function TFunctionParams.ParamByName(const AName: string): TFunctionParam;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    if SameText(Items[I].Name, AName) then
      Exit(Items[I]);
  Result := nil;
end;

end.
