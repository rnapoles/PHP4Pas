/// Turns a script file's text into code that zend_eval_* accepts.
unit PhpExt.Engine.Source;

{$I ../PhpExt.inc}

interface

/// Eval starts in PHP mode: drop the opening tag, or leave PHP mode for text.
function ToEvalSource(const Script: RawByteString): RawByteString;

implementation

function ToEvalSource(const Script: RawByteString): RawByteString;
var
  Start: Integer;
begin
  Start := 1;
  if Copy(Script, 1, 3) = #$EF#$BB#$BF then
    Start := 4;
  { dropping the tag keeps declare(strict_types=1) as the first statement }
  if (Copy(Script, Start, 5) = '<?php') and
     ((Length(Script) = Start + 4) or (Script[Start + 5] in [' ', #9, #10, #13])) then
    Result := Copy(Script, Start + 5, MaxInt)
  else
    Result := '?>' + Copy(Script, Start, MaxInt);
end;

end.
