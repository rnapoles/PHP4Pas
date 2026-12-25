/// TPHPLibrary: PHP functions implemented by Pascal events.
unit PhpExt.Components.PhpLibrary;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.PhpFunctions;

type
  TPHPLibrary = class(TComponent)
  private
    FLibraryName: string;
    FFunctions: TPHPFunctions;
    procedure SetFunctions(Value: TPHPFunctions);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property LibraryName: string read FLibraryName write FLibraryName;
    property Functions: TPHPFunctions read FFunctions write SetFunctions;
  end;

implementation

constructor TPHPLibrary.Create(AOwner: TComponent);
begin
  inherited;
  FFunctions := TPHPFunctions.Create(Self);
end;

destructor TPHPLibrary.Destroy;
begin
  inherited; { notifies engines and proxies first }
  FFunctions.Free;
end;

procedure TPHPLibrary.SetFunctions(Value: TPHPFunctions);
begin
  FFunctions.Assign(Value);
end;

end.
