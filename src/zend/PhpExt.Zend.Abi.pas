/// Binary layout of the Zend structures used (PHP 8.0 - 8.6, 64-bit).
unit PhpExt.Zend.Abi;

{$I ../PhpExt.inc}

{$IFNDEF CPU64BITS}{$IFNDEF CPU64}
  {$MESSAGE FATAL 'Only 64-bit targets are supported'}
{$ENDIF}{$ENDIF}

interface

const
{$IF DEFINED(PHP80)}
  PhpModuleApi = 20200930;
{$ELSEIF DEFINED(PHP81)}
  PhpModuleApi = 20210902;
{$ELSEIF DEFINED(PHP82)}
  PhpModuleApi = 20220829;
{$ELSEIF DEFINED(PHP83)}
  PhpModuleApi = 20230831;
{$ELSEIF DEFINED(PHP84)}
  PhpModuleApi = 20240924;
{$ELSEIF DEFINED(PHP85)}
  PhpModuleApi = 20250925;
{$ELSEIF DEFINED(PHP86)}
  PhpModuleApi = 20261112;
{$IFEND}
  { Without PHP80 ... PHP86 there is no PhpModuleApi, so building an extension
    still fails; hosts need only the version independent layout. }

  PhpZts = {$IFDEF PHPZTS}1{$ELSE}0{$ENDIF};
  PhpThreadTag = {$IFDEF PHPZTS}',TS'{$ELSE}',NTS'{$ENDIF};
  { Official Windows builds append the Visual Studio toolset. }
{$IFDEF MSWINDOWS}
  PhpBuildSystem = {$IF DEFINED(PHP84) OR DEFINED(PHP85) OR DEFINED(PHP86)}',VS17'
    {$ELSE}',VS16'{$IFEND};
{$ELSE}
  PhpBuildSystem = '';
{$ENDIF}

  IS_UNDEF = 0;
  IS_NULL = 1;
  IS_FALSE = 2;
  IS_TRUE = 3;
  IS_LONG = 4;
  IS_DOUBLE = 5;
  IS_STRING = 6;
  IS_ARRAY = 7;
  IS_OBJECT = 8;
  IS_RESOURCE = 9;
  IS_REFERENCE = 10;
  IS_INDIRECT = 12;
  PhpUserConstant = $7FFFFF; { module number of constants made at run time }
  ZendIniSystem = 4;
  ZendIniStageRuntime = 16;
  MayBeCallable = 1 shl 12;
  ZvalRefcountedFlags = $FF00;
  ZvalResourceRefcounted = IS_RESOURCE or (1 shl 8);
  { offset of bailout in zend_executor_globals, measured for 8.0 - 8.6 }
  ExecutorBailoutOffset = 416;
  { symbol_table precedes included_files (56 bytes each) and bailout }
  ExecutorSymbolTableOffset = ExecutorBailoutOffset - 112;
  { zend_type masks used in arginfo }
  MayBeNull = 1 shl IS_NULL;
  MayBeBool = (1 shl IS_FALSE) or (1 shl IS_TRUE);
  MayBeLong = 1 shl IS_LONG;
  MayBeDouble = 1 shl IS_DOUBLE;
  MayBeString = 1 shl IS_STRING;
  MayBeArray = 1 shl IS_ARRAY;
  MayBeVoid = 1 shl 14;
  MayBeAny = $3FE;
  ArgByReference = 1 shl 25;

  HashKeyIsString = 1;
  HashKeyIsLong = 2;
  ZendAccPublic = 1;
  ZendAccProtected = 2;
  ZendAccPrivate = 4;
  ZendAccStatic = $10;
  ZendAccAbstract = $40;

  { offsets in zend_class_entry, measured with offsetof on each php-src branch }
  ClassNameOffset = 8;
  ClassBufferSize = 1024; { larger than sizeof(zend_class_entry) }
  ClassFunctionsOffset = {$IF DEFINED(PHP80)}440{$ELSEIF DEFINED(PHP81)}472
    {$ELSEIF DEFINED(PHP82)}480{$ELSEIF DEFINED(PHP83)}488
    {$ELSEIF DEFINED(PHP86)}512{$ELSE}504{$IFEND};
  { 0: the engine assigns the default handlers itself (before PHP 8.3) }
  ClassHandlersOffset = {$IF DEFINED(PHP86)}368
    {$ELSEIF DEFINED(PHP83) OR DEFINED(PHP84) OR DEFINED(PHP85)}360{$ELSE}0{$IFEND};
  ZvalTypeMask = $FF;
  ZvalStringRefcounted = IS_STRING or (1 shl 8);
  { refcounted and collectable }
  ZvalArrayRefcounted = IS_ARRAY or (3 shl 8);
  ZendStringGcInfo = IS_STRING or (1 shl 4); { not cycle-collectable }
  ZendSuccess = 0;

type
  TZval = record
    Value: record
      case Byte of
        0: (Lval: Int64);
        1: (Ptr: Pointer);
        2: (Dval: Double);
    end;
    TypeInfo: Cardinal;
    Extra: Cardinal; { u2: argument count in execute_data.This }
  end;
  PZval = ^TZval;

  TZendString = record
    RefCount: Cardinal;
    TypeInfo: Cardinal;
    Hash: UInt64;
    Len: NativeUInt;
    Val: array[0..0] of Byte;
  end;
  PZendString = ^TZendString;

  TZendReference = record
    Gc: UInt64;
    Val: TZval;
    Sources: Pointer; { non-nil when bound to a typed property }
  end;
  PZendReference = ^TZendReference;

  { Leading fields of zend_internal_function. }
  TZendFunctionHead = record
    Kind: array[0..3] of Byte;
    Flags: Cardinal;
    FunctionName: PZendString;
    Scope: Pointer; { declaring class, nil for plain functions }
  end;
  PZendFunctionHead = ^TZendFunctionHead;

  TZendExecuteData = record
    Opline, Call, ReturnValue: Pointer;
    Func: PZendFunctionHead;
    This: TZval;
    PrevExecuteData, SymbolTable, RunTimeCache, ExtraNamedParams: Pointer;
  end;
  PZendExecuteData = ^TZendExecuteData;

  TZifHandler = procedure(ExecuteData: PZendExecuteData; ReturnValue: PZval); cdecl;

  TZendArgInfo = record
    Name: Pointer; { entry 0 stores the required argument count here }
    TypePtr: Pointer;
    TypeMask: Cardinal;
    DefaultValue: PAnsiChar;
  end;
  PZendArgInfo = ^TZendArgInfo;

  TZendFunctionEntry = record
    FName: PAnsiChar;
    Handler: TZifHandler;
    ArgInfo: PZendArgInfo;
    NumArgs: Cardinal;
    Flags: {$IFDEF PHP86}UInt64{$ELSE}Cardinal{$ENDIF};
{$IF DEFINED(PHP84) OR DEFINED(PHP85) OR DEFINED(PHP86)}
    FramelessInfos: Pointer;
    DocComment: PAnsiChar;
{$IFEND}
  end;
  PZendFunctionEntry = ^TZendFunctionEntry;

  TZendModuleEntry = record
    Size: Word;
    ZendApi: Cardinal;
    ZendDebug: Byte;
    Zts: Byte;
    IniEntry, Deps: Pointer;
    Name: PAnsiChar;
    Functions: PZendFunctionEntry;
    ModuleStartup, ModuleShutdown, RequestStartup, RequestShutdown: Pointer;
    InfoFunc: Pointer;
    Version: PAnsiChar;
    GlobalsSize: NativeUInt;
    GlobalsPtr, GlobalsCtor, GlobalsDtor, PostDeactivate: Pointer;
    ModuleStarted: Integer;
    ModuleType: Byte;
    Handle: Pointer;
    ModuleNumber: Integer;
    BuildId: PAnsiChar;
  end;
  PZendModuleEntry = ^TZendModuleEntry;

type
  { zend_type, passed by value to zend_declare_typed_property }
  TZendType = record
    TypePtr: Pointer;
    TypeMask: Cardinal;
  end;

  TZendResource = record
    RefCount, GcInfo: Cardinal;
{$IFDEF PHP80}
    Handle, Kind: Integer;
{$ELSE}
    Handle: Int64;
    Kind: Integer;
{$ENDIF}
    Ptr: Pointer;
  end;
  PZendResource = ^TZendResource;

implementation

end.
