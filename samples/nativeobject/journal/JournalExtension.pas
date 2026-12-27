/// class Journal: an append-only log. Each PHP object owns one open file,
/// closed by close() or when PHP destroys the object.
unit JournalExtension;

{$I ../../../src/PhpExt.inc}

interface

uses
  {$IFNDEF FPC}System.Classes{$ELSE}Classes{$ENDIF},
  PhpExt.Components.PHPExtension, PhpExt.Components.PHPClass,
  PhpExt.Components.PHPClassInstance, PhpExt.Components.FunctionParams;

type
  TJournalModule = class(TComponent)
  private
    FExtension: TPHPExtension;
    procedure Construct(Sender: TObject; Instance: TPHPClassInstance;
      Parameters: TFunctionParams; var ReturnValue: Variant);
    procedure Append(Sender: TObject; Instance: TPHPClassInstance;
      Parameters: TFunctionParams; var ReturnValue: Variant);
    procedure Close(Sender: TObject; Instance: TPHPClassInstance;
      Parameters: TFunctionParams; var ReturnValue: Variant);
    procedure DeclareClass;
  public
    constructor Create(AOwner: TComponent); override;
    property Extension: TPHPExtension read FExtension;
  end;

implementation

uses
  {$IFNDEF FPC}System.SysUtils, System.Variants{$ELSE}SysUtils, Variants{$ENDIF},
  PhpExt.Core.Signature, PhpExt.Core.ExtensionError,
  PhpExt.Components.PHPClassMethod, JournalFile;

constructor TJournalModule.Create(AOwner: TComponent);
begin
  inherited;
  FExtension := TPHPExtension.Create(Self);
  FExtension.ModuleName := 'pas_journal';
  DeclareClass;
end;

procedure TJournalModule.DeclareClass;
var
  Journal: TPHPClass;

  function Method(const Name: string; Handler: TPHPClassMethodExecute): TPHPClassMethod;
  begin
    Result := Journal.Methods.Add;
    Result.Name := Name;
    Result.OnExecute := Handler;
  end;

  procedure TextArgument(Target: TPHPClassMethod; const Name: string);
  begin
    Target.Parameters.Add.Name := Name;
  end;

begin
  Journal := TPHPClass.Create(Self);
  Journal.PHPClassName := 'Journal';
  Journal.NativeObject := True;
  Journal.Extension := FExtension;
  TextArgument(Method('__construct', Construct), 'path');
  TextArgument(Method('append', Append), 'line');
  Method('close', Close);
end;

procedure TJournalModule.Construct(Sender: TObject; Instance: TPHPClassInstance;
  Parameters: TFunctionParams; var ReturnValue: Variant);
var
  Path: string;
begin
  Path := VarToStr(Parameters[0].Value);
  { applies open_basedir and refuses relative paths and wrappers }
  Instance.PhpObject.CheckFileAccess(UTF8Encode(Path));
  Instance.AttachNative(TJournalFile.Create(Path));
end;

procedure TJournalModule.Append(Sender: TObject; Instance: TPHPClassInstance;
  Parameters: TFunctionParams; var ReturnValue: Variant);
var
  Target: TJournalFile;
begin
  Target := TJournalFile(Instance.Native(TJournalFile));
  ReturnValue := Target.Append(UTF8Encode(VarToStr(Parameters[0].Value)));
end;

procedure TJournalModule.Close(Sender: TObject; Instance: TPHPClassInstance;
  Parameters: TFunctionParams; var ReturnValue: Variant);
begin
  Instance.ReleaseNative;
end;

end.
