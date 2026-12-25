/// A component for the object instance tests.
unit TestTarget;

{$I ../../src/PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF};

type
  TTestTarget = class(TComponent)
  private
    FCaption: string;
    FEnabled: Boolean;
    FNested: TComponent;
    FClicks: Integer;
  public
    property Clicks: Integer read FClicks write FClicks;
  published
    property Caption: string read FCaption write FCaption;
    property Enabled: Boolean read FEnabled write FEnabled;
    property Nested: TComponent read FNested write FNested;
  end;

implementation

end.
