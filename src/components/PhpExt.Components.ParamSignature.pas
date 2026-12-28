/// Turns published parameters into PHP parameters.
unit PhpExt.Components.ParamSignature;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Signature, PhpExt.Components.FunctionParams;

type
  TPhpParamArray = array of TPhpParam;

/// Unless Strict, parameters other than arrays and callables are untyped in PHP.
function ParamsSignature(Params: TFunctionParams;
  Strict: Boolean = False): TPhpParamArray;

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

{ Untyped parameters accept anything; the binder converts to ParamType. }
function DeclaredParam(Source: TFunctionParam; const Name: string;
  Strict: Boolean): TPhpParam;
begin
  { arrays and callables are always declared: PHP has to marshal them }
  if not Strict and not (Source.ParamType in [ptArray, ptCallable]) then
    Exit(Param(UTF8Encode(Name), ptMixed));
  Result := Param(UTF8Encode(Name), Source.ParamType);
  if (Source.Nullable or (Source.Optional and Source.DefaultIsNull)) and
    (Source.ParamType <> ptMixed) then
    Result := Result.AsNullable;
end;

function ParamsSignature(Params: TFunctionParams;
  Strict: Boolean): TPhpParamArray;
var
  I: Integer;
  Name: string;
begin
  Result := nil;
  SetLength(Result, Params.Count);
  for I := 0 to High(Result) do
  begin
    Name := Params[I].Name;
    if Name = '' then
      Name := 'arg' + IntToStr(I + 1);
    Result[I] := DeclaredParam(Params[I], Name, Strict);
    if Params[I].Optional then
      Result[I] := Result[I].WithDefault(DeclaredDefault(Params[I], Name));
  end;
end;

end.
