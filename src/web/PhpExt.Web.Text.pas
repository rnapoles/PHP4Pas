/// Converts host strings to the bytes PHP sees.
unit PhpExt.Web.Text;

{$I ../PhpExt.inc}

interface

function ToPhpBytes(const Value: string): RawByteString;

implementation

function ToPhpBytes(const Value: string): RawByteString;
begin
{$IFDEF FPC}
  Result := Value; { already bytes, UTF-8 in LCL and FCL applications }
{$ELSE}
  Result := UTF8Encode(Value);
{$ENDIF}
end;

end.
