{ Compiler settings and PHP version symbols shared by every unit.

  SELECT ONE PHP VERSION, the minor version of the PHP library you use. Either
  pass it to the compiler (-dPHP83, as the Makefiles do, or in the project's
  conditional defines) or remove the dot from one line below, never both. }

{.$DEFINE PHP80}
{.$DEFINE PHP81}
{.$DEFINE PHP82}
{.$DEFINE PHP83}
{.$DEFINE PHP84}
{.$DEFINE PHP85}
{.$DEFINE PHP86}

{ Thread safe PHP (php8ts.dll or a ZTS libphp.so) }
{.$DEFINE PHPZTS}

{ Do not define the symbols below by hand.

  PHP8x0 means "PHP 8.x or later". Use it for what a release introduced and
  later releases kept. PHP8x (above) means exactly that release: use it for
  values that differ from release to release, such as structure offsets. }

{$IFDEF PHP86}{$DEFINE PHP860}{$ENDIF}
{$IF DEFINED(PHP85) OR DEFINED(PHP860)}{$DEFINE PHP850}{$IFEND}
{$IF DEFINED(PHP84) OR DEFINED(PHP850)}{$DEFINE PHP840}{$IFEND}
{$IF DEFINED(PHP83) OR DEFINED(PHP840)}{$DEFINE PHP830}{$IFEND}
{$IF DEFINED(PHP82) OR DEFINED(PHP830)}{$DEFINE PHP820}{$IFEND}
{$IF DEFINED(PHP81) OR DEFINED(PHP820)}{$DEFINE PHP810}{$IFEND}
{$IF DEFINED(PHP80) OR DEFINED(PHP810)}{$DEFINE PHP800}{$IFEND}

{ two selected versions would silently pick one structure layout }
{$IF (DEFINED(PHP80) AND (DEFINED(PHP81) OR DEFINED(PHP82) OR DEFINED(PHP83) OR DEFINED(PHP84) OR DEFINED(PHP85) OR DEFINED(PHP86)))
  OR (DEFINED(PHP81) AND (DEFINED(PHP82) OR DEFINED(PHP83) OR DEFINED(PHP84) OR DEFINED(PHP85) OR DEFINED(PHP86)))
  OR (DEFINED(PHP82) AND (DEFINED(PHP83) OR DEFINED(PHP84) OR DEFINED(PHP85) OR DEFINED(PHP86)))
  OR (DEFINED(PHP83) AND (DEFINED(PHP84) OR DEFINED(PHP85) OR DEFINED(PHP86)))
  OR (DEFINED(PHP84) AND (DEFINED(PHP85) OR DEFINED(PHP86)))
  OR (DEFINED(PHP85) AND DEFINED(PHP86))}
  {$MESSAGE FATAL 'Select only one PHP version (PHP80 ... PHP86)'}
{$IFEND}

{ Application functions, classes, TPHPLibrary and PasObject inside the engine }
{$IFDEF PHP830}
  {$DEFINE PHPHOSTFUNCTIONS}
{$ENDIF}

{$IFDEF FPC}
  {$MODE DELPHI}
  {$PACKRECORDS C}
{$ELSE}
  {$ALIGN 8}
{$ENDIF}
{$Q+} { integer overflow checks }
{$R+} { range checks }
