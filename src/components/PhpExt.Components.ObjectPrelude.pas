/// PHP code that gives a script its objects.
unit PhpExt.Components.ObjectPrelude;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF};

/// Names holds variable names; Objects[] holds their handles.
function ObjectPrelude(Names: TStrings): RawByteString;

implementation

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};

const
  ProxyClass: RawByteString =
    'if (!class_exists(''PasObject'', false)) {' + #10 +
    '  final class PasObject {' + #10 +
    '    public function __construct(private int $handle) {}' + #10 +
    '    public function __get($name) {' + #10 +
    '      $child = pas_object_child($this->handle, $name);' + #10 +
    '      return $child ? new self($child) : pas_object_get($this->handle, $name);' + #10 +
    '    }' + #10 +
    '    public function __set($name, $value) { pas_object_set($this->handle, $name, $value); }' + #10 +
    '    public function __call($name, $arguments) {' + #10 +
    '      return pas_object_call($this->handle, $name, $arguments);' + #10 +
    '    }' + #10 +
    '  }' + #10 +
    '}' + #10;

function ObjectPrelude(Names: TStrings): RawByteString;
var
  I: Integer;
begin
  Result := '';
  if Names.Count = 0 then
    Exit;
  Result := ProxyClass;
  for I := 0 to Names.Count - 1 do
    Result := Result + '$' + UTF8Encode(Names[I]) + ' = new PasObject(' +
      RawByteString(AnsiString(IntToStr(NativeInt(Names.Objects[I])))) + ');' + #10;
end;

end.
