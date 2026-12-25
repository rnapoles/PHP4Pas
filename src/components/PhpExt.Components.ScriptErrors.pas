/// Error types and events of TPhpScript.
unit PhpExt.Components.ScriptErrors;

{$I ../PhpExt.inc}

interface

uses
  PhpExt.Embed.Errors;

type
  TPHPErrorType = (etError, etWarning, etParse, etNotice, etCoreError,
    etCoreWarning, etCompileError, etCompileWarning, etUserError,
    etUserWarning, etUserNotice, etUnknown);

  TPHPErrorEvent = procedure(Sender: TObject; AText: string;
    AType: TPHPErrorType; AFileName: string; ALineNo: Integer) of object;
  TPHPLogMessage = procedure(Sender: TObject; AText: string) of object;

function ErrorTypeOf(const Error: TPhpError): TPHPErrorType;

implementation

function ErrorTypeOf(const Error: TPhpError): TPHPErrorType;
const
  Names: array[TPHPErrorType] of string = ('E_ERROR', 'E_WARNING', 'E_PARSE',
    'E_NOTICE', 'E_CORE_ERROR', 'E_CORE_WARNING', 'E_COMPILE_ERROR',
    'E_COMPILE_WARNING', 'E_USER_ERROR', 'E_USER_WARNING', 'E_USER_NOTICE', '');
var
  Value: TPHPErrorType;
begin
  for Value := Low(TPHPErrorType) to Pred(etUnknown) do
    if Error.TypeName = Names[Value] then
      Exit(Value);
  if Error.Kind in [pekException, pekFatal] then
    Result := etError
  else
    Result := etUnknown;
end;

end.
