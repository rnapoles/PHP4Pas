/// A reference from a script to a TPHPLibrary.
unit PhpExt.Components.LibraryRef;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.PhpLibrary;

type
  TPhpLibraryRef = class(TCollectionItem)
  private
    FTarget: TPHPLibrary;
    procedure SetTarget(Value: TPHPLibrary);
  published
    property Target: TPHPLibrary read FTarget write SetTarget;
  end;

implementation

uses
  PhpExt.Components.LibraryRefs;

procedure TPhpLibraryRef.SetTarget(Value: TPHPLibrary);
begin
  FTarget := Value;
  if Value <> nil then
    TPhpLibraryRefs(Collection).Assigned(Value);
end;

end.
