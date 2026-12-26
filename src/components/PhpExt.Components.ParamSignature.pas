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
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF},
  PhpExt.Core.Types, PhpExt.Core.ExtensionError,
  PhpExt.Components.FunctionParam, PhpExt.Components.DeclaredValue;

function DeclaredDefault(Source: TFunctionParam; const Name: string): TPhpValue;
begin
  if Source.DefaultIsNull then
    Exit(TPhpValue.Null);
  if not TryTextToDeclared(Source.ParamType, Source.DefaultValue, Result) then
    raise EPhpExtension.CreateFmt('Parameter %s: invalid default value', [Name]);
end;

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
    if Params[I].Optional then
      Result[I] := Result[I].WithDefault(DeclaredDefault(Params[I], Name));
  end;
end;

end.
