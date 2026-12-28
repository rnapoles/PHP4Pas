/// An application object that scripts call back into.
unit TestApplication;

{$I ../../src/PhpExt.inc}

interface

uses
  PhpExt.Core.Types, PhpExt.Core.ArgumentList, PhpExt.Core.PhpObject;

type
  TTestApplication = class
  public
    Title: RawByteString;
    OnReenter: procedure;
    function GetTitle(const Args: IArgumentList): TPhpValue;
    function SetTitle(const Args: IArgumentList): TPhpValue;
    function Fail(const Args: IArgumentList): TPhpValue;
    function Reenter(const Args: IArgumentList): TPhpValue;
    function Greet(const Self: IPhpObject; const Args: IArgumentList): TPhpValue;
  end;

implementation

uses
  PhpExt.Core.ExtensionError;

function TTestApplication.GetTitle(const Args: IArgumentList): TPhpValue;
begin
  Result := TPhpValue.FromString(Title);
end;

function TTestApplication.SetTitle(const Args: IArgumentList): TPhpValue;
begin
  Title := Args.AsString(0);
  Result := TPhpValue.Null;
end;

function TTestApplication.Fail(const Args: IArgumentList): TPhpValue;
begin
  Result := TPhpValue.Null;
  raise EPhpExtension.Create('application says no');
end;

function TTestApplication.Reenter(const Args: IArgumentList): TPhpValue;
begin
  try
    OnReenter;
    Result := TPhpValue.FromBool(False);
  except
    Result := TPhpValue.FromBool(True); { refused, as it must be }
  end;
end;

function TTestApplication.Greet(const Self: IPhpObject;
  const Args: IArgumentList): TPhpValue;
begin
  Result := TPhpValue.FromString(Title);
end;

end.
