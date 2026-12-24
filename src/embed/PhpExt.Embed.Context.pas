/// Values and settings of one script run, and what comes back from it.
unit PhpExt.Embed.Context;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Embed.Contracts, PhpExt.Embed.PhpRuntime;

type
  { skUnassigned: the variable is read back but not set before the run }
  TPhpScalarKind = (skUnassigned, skNull, skBool, skInt, skFloat, skString);

  { Text is canonical: '1'/'0' for booleans, '.' as decimal separator }
  TPhpNamed = record
    Name: RawByteString;
    Kind: TPhpScalarKind;
    Text: RawByteString;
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

  IPhpContextRuntime = interface(IPhpRuntime)
    ['{3F6C1A8E-9B2D-4C47-A5E1-7D0F4B93C265}']
    /// True when constants and variables are registered with Zend functions.
    function NativeValues: Boolean;
    function RunFileWith(const FileName: string;
      Context: TPhpRunContext): TPhpRunResult;
  end;

procedure AddNamed(var List: TPhpNamedList; const Name: RawByteString;
  Kind: TPhpScalarKind; const Text: RawByteString);

implementation

procedure AddNamed(var List: TPhpNamedList; const Name: RawByteString;
  Kind: TPhpScalarKind; const Text: RawByteString);
begin
  SetLength(List, Length(List) + 1);
  List[High(List)].Name := Name;
  List[High(List)].Kind := Kind;
  List[High(List)].Text := Text;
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
