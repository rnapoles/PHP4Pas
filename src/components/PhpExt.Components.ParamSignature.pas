/// Turns published parameters into PHP parameters.
unit PhpExt.Components.ParamSignature;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Signature, PhpExt.Components.FunctionParams;

type
  TPhpParamArray = array of TPhpParam;

/// Parameters are untyped in PHP; FunctionCall converts them to ParamType.
function ParamsSignature(Params: TFunctionParams): TPhpParamArray;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};

function ParamsSignature(Params: TFunctionParams): TPhpParamArray;
var
  I: Integer;
  Name: string;
begin
  SetLength(Result, Params.Count);
  for I := 0 to High(Result) do
  begin
    Name := Params[I].Name;
    if Name = '' then
      Name := 'arg' + IntToStr(I + 1);
    Result[I] := Param(UTF8Encode(Name), ptMixed);
  end;
end;

end.
