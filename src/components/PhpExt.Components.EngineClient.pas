/// A component that follows the life of an engine.
unit PhpExt.Components.EngineClient;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF};

type
  TPhpEngineClient = class(TComponent)
  public
    procedure EngineStarted; virtual;
    procedure EngineStopped; virtual;
    /// Appends the TPHPLibrary instances this client needs.
    procedure CollectLibraries(List: TList); virtual;
    /// True when the client exposes objects to PHP.
    function NeedsObjects: Boolean; virtual;
  end;

implementation

procedure TPhpEngineClient.EngineStarted;
begin
end;

procedure TPhpEngineClient.EngineStopped;
begin
end;

function TPhpEngineClient.NeedsObjects: Boolean;
begin
  Result := False;
end;

procedure TPhpEngineClient.CollectLibraries(List: TList);
begin
end;

end.
