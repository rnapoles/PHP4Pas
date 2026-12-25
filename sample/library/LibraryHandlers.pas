/// The Pascal code behind the PHP functions of the sample library.
unit LibraryHandlers;

{$I ../../src/PhpExt.inc}

interface

uses
  PhpExt.Components.FunctionParams;

type
  TLibraryHandlers = class
  public
    procedure Greet(Sender: TObject; Parameters: TFunctionParams;
      var ReturnValue: Variant);
    procedure RepeatText(Sender: TObject; Parameters: TFunctionParams;
      var ReturnValue: Variant);
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils, System.Variants{$ELSE}SysUtils, Variants{$ENDIF},
  PhpExt.Core.ArgumentError;

const
  MaxRepeat = 1000;

{ test01(string $name): string }
procedure TLibraryHandlers.Greet(Sender: TObject; Parameters: TFunctionParams;
  var ReturnValue: Variant);
begin
  ReturnValue := 'Hello, ' + VarToStr(Parameters.ParamByName('name').Value);
end;

{ test02(string $text, int $times): string }
procedure TLibraryHandlers.RepeatText(Sender: TObject;
  Parameters: TFunctionParams; var ReturnValue: Variant);
var
  Text, Joined: string;
  Times, I: Integer;
begin
  Text := VarToStr(Parameters.ParamByName('text').Value);
  Times := Parameters.ParamByName('times').Value;
  if (Times < 0) or (Times > MaxRepeat) then
    { PHP catches this as InvalidArgumentException, with the message }
    raise EPhpArgument.Create('times is out of range');
  Joined := '';
  for I := 1 to Times do
    Joined := Joined + Text;
  ReturnValue := Joined;
end;

end.
