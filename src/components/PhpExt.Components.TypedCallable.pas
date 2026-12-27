/// Opt-in typing shared by functions, class methods and interface methods.
unit PhpExt.Components.TypedCallable;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Core.Signature;

type
  TTypedCallable = class(TCollectionItem)
  private
    FStrictTypes: Boolean;
    FReturnType: TPhpType;
    FReturnNullable: Boolean;
  public
    constructor Create(ACollection: TCollection); override;
    procedure Assign(Source: TPersistent); override;
  published
    /// Declares each ParamType and ReturnType to PHP; mismatches raise TypeError.
    property StrictTypes: Boolean read FStrictTypes write FStrictTypes default False;
    /// Used with StrictTypes: ptMixed, ptBool, ptInt, ptFloat, ptString, ptArray or ptVoid.
    property ReturnType: TPhpType read FReturnType write FReturnType default ptMixed;
    property ReturnNullable: Boolean read FReturnNullable write FReturnNullable default False;
  end;

implementation

constructor TTypedCallable.Create(ACollection: TCollection);
begin
  inherited;
  FReturnType := ptMixed;
end;

procedure TTypedCallable.Assign(Source: TPersistent);
begin
  if Source is TTypedCallable then
  begin
    FStrictTypes := TTypedCallable(Source).FStrictTypes;
    FReturnType := TTypedCallable(Source).FReturnType;
    FReturnNullable := TTypedCallable(Source).FReturnNullable;
  end
  else
    inherited;
end;

end.
