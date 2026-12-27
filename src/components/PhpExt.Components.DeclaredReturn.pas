/// The return type a callable declares to PHP.
unit PhpExt.Components.DeclaredReturn;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Signature, PhpExt.Components.TypedCallable;

function DeclaredReturn(Source: TTypedCallable): TPhpType;
function DeclaredReturnNullable(Source: TTypedCallable): Boolean;

implementation

uses
  PhpExt.Core.ExtensionError;

function DeclaredReturn(Source: TTypedCallable): TPhpType;
begin
  if not Source.StrictTypes then
    Exit(ptMixed);
  Result := Source.ReturnType;
  if not (Result in [ptMixed, ptBool, ptInt, ptFloat, ptString, ptArray, ptVoid]) then
    raise EPhpExtension.Create('Events cannot return this ReturnType');
end;

function DeclaredReturnNullable(Source: TTypedCallable): Boolean;
begin
  Result := Source.StrictTypes and Source.ReturnNullable;
end;

end.
