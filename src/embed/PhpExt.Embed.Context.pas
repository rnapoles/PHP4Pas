/// Values and settings of one script run, and what comes back from it.
unit PhpExt.Embed.Context;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Core.Types;

type
  { Assigned False: the variable is read back but not set before the run }
  TPhpNamed = record
    Name: RawByteString;
    Assigned: Boolean;
    Value: TPhpValue;
  end;

  TPhpNamedList = array of TPhpNamed;

  TPhpRunContext = class
  public
    IniPath: string;                 { process backend: passed with -c }
    Settings: TPhpNamedList;         { override php.ini for this run }
    Constants, Variables: TPhpNamedList;
    Wanted: array of RawByteString;  { variables to read back }
    Results: TPhpNamedList;
    RegisterGlobals: Boolean;        { False: variables are put into $_GET }
    { set by RunScriptFile: what the engine has to do natively }
    NativeConstants, NativeVariables: Boolean;
    Failure: string;
    constructor Create;
    procedure Want(const Name: RawByteString);
  end;

procedure AddNamed(var List: TPhpNamedList; const Name: RawByteString;
  const Value: TPhpValue; Assigned: Boolean = True);

implementation

procedure AddNamed(var List: TPhpNamedList; const Name: RawByteString;
  const Value: TPhpValue; Assigned: Boolean);
begin
  SetLength(List, Length(List) + 1);
  List[High(List)].Name := Name;
  List[High(List)].Value := Value;
  List[High(List)].Assigned := Assigned;
end;

constructor TPhpRunContext.Create;
begin
  inherited Create;
  RegisterGlobals := True;
end;

procedure TPhpRunContext.Want(const Name: RawByteString);
var
  I: Integer;
begin
  for I := 0 to High(Wanted) do
    if Wanted[I] = Name then
      Exit;
  SetLength(Wanted, Length(Wanted) + 1);
  Wanted[High(Wanted)] := Name;
end;

end.
