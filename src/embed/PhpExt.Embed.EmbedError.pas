unit PhpExt.Embed.EmbedError;

{$I ../PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.SysUtils{$ELSE}SysUtils{$ENDIF};


type
  EPhpEmbed = class(Exception);

implementation

end.
