library bdb;

{$mode objfpc}{$H+}
{$codepage utf8}
{$SetPEOSVersion 6.1}
{$SetPESubsysVersion 6.1}

uses
  Windows, SysUtils, Classes, ActiveX, ComObj, ComServ, Registry;

const
  CLSID_BtBatteryBand: TGUID = '{9A4B2C3D-5E6F-7081-92A3-B4C5D6E7F809}';
  CATID_DeskBand: TGUID      = '{00021492-0000-0000-C000-000000000046}';

  BAND_MIN_WIDTH    = 115;
  BAND_ACTUAL_WIDTH = 125;
  ICON_FONT_HEIGHT  = 20;

  DIGCF_PRESENT        = $00000002;
  DIGCF_ALLCLASSES     = $00000004;
  DN_STARTED           = $00000008;
  CR_SUCCESS           = $00000000;
  DEVPROP_TYPE_BOOLEAN = $00000011;
  DEVPROP_TRUE         = $FF;
  CLEARTYPE_QUALITY    = 5;

  DBIM_MINSIZE   = $0001;
  DBIM_MAXSIZE   = $0002;
  DBIM_ACTUAL    = $0008;
  DBIM_TITLE     = $0010;
  DBIM_MODEFLAGS = $0020;
  DBIMF_NORMAL   = $0000;

  DTT_TEXTCOLOR  = $00000001;
  DTT_COMPOSITED = $00002000;

  TOOLTIPS_CLASSW    = 'tooltips_class32';
  TTS_ALWAYSTIP      = $01;
  TTS_NOPREFIX       = $02;
  TTF_SUBCLASS       = $0010;
  TTM_SETMAXTIPWIDTH = $0418;
  TTM_ADDTOOLW       = $0432;
  TTM_NEWTOOLRECTW   = $0434;
  TTM_UPDATETIPTEXTW = $0439;

  ICON_BLUETOOTH = WideChar($E702);
  ICON_MOUSE     = WideChar($E962);
  ICON_KEYBOARD  = WideChar($E765);
  ICON_HEADSET   = WideChar($E7F6);
  ICON_GAMEPAD   = WideChar($E7FC);
  ICON_PHONE     = WideChar($E8EA);

type
  TWideBuf = array[0..511] of WideChar;

  TDevPropKey = record
    fmtid: TGUID;
    pid: ULONG;
  end;

  TSPDevInfoData = record
    cbSize: DWORD;
    ClassGuid: TGUID;
    DevInst: DWORD;
    Reserved: ULONG_PTR;
  end;
  PSPDevInfoData = ^TSPDevInfoData;

  TDeskBandInfo = record
    dwMask: DWORD;
    ptMinSize: TPointL;
    ptMaxSize: TPointL;
    ptIntegral: TPointL;
    ptActual: TPointL;
    wszTitle: array[0..255] of WideChar;
    dwModeFlags: DWORD;
    crBkgnd: COLORREF;
  end;

  TDTTOpts = record
    dwSize: DWORD;
    dwFlags: DWORD;
    crText: COLORREF;
    crBorder: COLORREF;
    crShadow: COLORREF;
    iTextShadowType: Integer;
    ptShadowOffset: TPoint;
    iBorderSize: Integer;
    iFontPropId: Integer;
    iColorPropId: Integer;
    iStateId: Integer;
    fApplyOverlay: BOOL;
    iGlowSize: Integer;
    pfnDrawTextCallback: Pointer;
    lParam: LPARAM;
  end;

  TToolInfoW = record
    cbSize: UINT;
    uFlags: UINT;
    hwnd: HWND;
    uId: UINT_PTR;
    rcTool: TRect;
    hinst: HINST;
    lpszText: PWideChar;
    lParam: LPARAM;
    lpReserved: Pointer;
  end;

  TBlendFunc = packed record
    BlendOp: Byte;
    BlendFlags: Byte;
    SourceConstantAlpha: Byte;
    AlphaFormat: Byte;
  end;

  TBtDeviceItem = record
    Name: UnicodeString;
    Battery: Byte;
    Icon: WideChar;
    Priority: Integer; // 4 = Gamepad/Xbox, 3 = Mouse, 2 = Headset/Phone, 1 = Keyboard, 0 = Generic BT
    UniqueKey: UnicodeString;
  end;

  IDockingWindow = interface(IOleWindow)
    ['{012DD920-7B26-11D0-8CA9-00A0C92DBFE8}']
    function ShowDW(fShow: BOOL): HResult; stdcall;
    function CloseDW(dwReserved: DWORD): HResult; stdcall;
    function ResizeBorderDW(prcBorder: PRect; punkToolbarSite: IUnknown; fReserved: BOOL): HResult; stdcall;
  end;

  IDeskBand = interface(IDockingWindow)
    ['{EB0FE172-1A3A-11D0-89B3-00A0C90A90AC}']
    function GetBandInfo(dwBandID, dwViewMode: DWORD; var pdbi: TDeskBandInfo): HResult; stdcall;
  end;

  IDeskBand2 = interface(IDeskBand)
    ['{79D16DE4-ABEE-4021-8D9D-9169B261D657}']
    function CanRenderComposited(out pfCanRenderComposited: BOOL): HResult; stdcall;
    function SetCompositionState(AEnabled: BOOL): HResult; stdcall;
    function GetCompositionState(out pfCompositionEnabled: BOOL): HResult; stdcall;
  end;

  TBtBatteryBand = class(TComObject, IOleWindow, IDockingWindow, IDeskBand, IDeskBand2, IObjectWithSite, IPersist, IPersistStream)
  private
    FSite: IUnknown;
    FParentWnd: HWND;
    FWnd: HWND;
    FCompositionEnabled: BOOL;
    procedure CreateBandWindow;
  public
    destructor Destroy; override;
    function GetWindow(out wnd: HWND): HResult; stdcall;
    function ContextSensitiveHelp(fEnterMode: BOOL): HResult; stdcall;
    function ShowDW(fShow: BOOL): HResult; stdcall;
    function CloseDW(dwReserved: DWORD): HResult; stdcall;
    function ResizeBorderDW(prcBorder: PRect; punkToolbarSite: IUnknown; fReserved: BOOL): HResult; stdcall;
    function GetBandInfo(dwBandID, dwViewMode: DWORD; var pdbi: TDeskBandInfo): HResult; stdcall;
    function CanRenderComposited(out pfCanRenderComposited: BOOL): HResult; stdcall;
    function SetCompositionState(AEnabled: BOOL): HResult; stdcall;
    function GetCompositionState(out pfCompositionEnabled: BOOL): HResult; stdcall;
    function SetSite(const pUnkSite: IUnknown): HResult; stdcall;
    function GetSite(const riid: TIID; out site: IUnknown): HResult; stdcall;
    function GetClassID(out classID: TCLSID): HResult; stdcall;
    function IsDirty: HResult; stdcall;
    function Load(const stm: IStream): HResult; stdcall;
    function Save(const stm: IStream; fClearDirty: BOOL): HResult; stdcall;
    function GetSizeMax(out cbSize: ULARGE_INTEGER): HResult; stdcall;
  end;

  TBtBandFactory = class(TComObjectFactory)
  public
    procedure UpdateRegistry(Register: Boolean); override;
  end;

function SetupDiGetClassDevsW(ClassGuid: PGUID; Enumerator: PWideChar; hwndParent: HWND; Flags: DWORD): THandle; stdcall; external 'setupapi.dll';
function SetupDiEnumDeviceInfo(DeviceInfoSet: THandle; MemberIndex: DWORD; DeviceInfoData: PSPDevInfoData): BOOL; stdcall; external 'setupapi.dll';
function SetupDiGetDevicePropertyW(DeviceInfoSet: THandle; DeviceInfoData: PSPDevInfoData; const PropertyKey: TDevPropKey; var PropertyType: ULONG; PropertyBuffer: PByte; PropertyBufferSize: DWORD; RequiredSize: PDWORD; Flags: DWORD): BOOL; stdcall; external 'setupapi.dll';
function SetupDiDestroyDeviceInfoList(DeviceInfoSet: THandle): BOOL; stdcall; external 'setupapi.dll';

function CM_Get_DevNode_Status(var pulStatus: ULONG; var pulProblemNumber: ULONG; dnDevInst: DWORD; ulFlags: ULONG): DWORD; stdcall; external 'cfgmgr32.dll';
function CM_Get_Parent(var pdnDevInst: DWORD; dnDevInst: DWORD; ulFlags: ULONG): DWORD; stdcall; external 'cfgmgr32.dll';
function CM_Get_Device_IDW(dnDevInst: DWORD; Buffer: PWideChar; BufferLen: ULONG; ulFlags: ULONG): DWORD; stdcall; external 'cfgmgr32.dll';
function CM_Get_DevNode_PropertyW(dnDevInst: DWORD; const PropertyKey: TDevPropKey; var PropertyType: ULONG; PropertyBuffer: PByte; var PropertyBufferSize: ULONG; ulFlags: ULONG): DWORD; stdcall; external 'cfgmgr32.dll';

function OpenThemeData(hwnd: HWND; pszClassList: PWideChar): THandle; stdcall; external 'uxtheme.dll';
function CloseThemeData(hTheme: THandle): HResult; stdcall; external 'uxtheme.dll';
function DrawThemeParentBackground(hwnd: HWND; hdc: HDC; prc: PRect): HResult; stdcall; external 'uxtheme.dll';
function DrawThemeTextEx(hTheme: THandle; hdc: HDC; iPartId, iStateId: Integer; pszText: PWideChar; cchText: Integer; dwTextFlags: DWORD; pRect: PRect; const pOptions: TDTTOpts): HResult; stdcall; external 'uxtheme.dll';

function GdiAlphaBlend(hdcDest: HDC; xoriginDest, yoriginDest, wDest, hDest: Integer; hdcSrc: HDC; xoriginSrc, yoriginSrc, wSrc, hSrc: Integer; ftn: TBlendFunc): BOOL; stdcall; external 'msimg32.dll' name 'AlphaBlend';
function WinRegisterClassW(const lpWndClass: WNDCLASSW): ATOM; stdcall; external 'user32.dll' name 'RegisterClassW';

var
  CachedDevices: array of TBtDeviceItem;
  CachedTipText: UnicodeString = '';
  FToolTipWnd: HWND = 0;

function IsLightTheme: Boolean;
var
  Reg: TRegistry;
begin
  Result := False;
  Reg := TRegistry.Create(KEY_READ);
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKeyReadOnly('Software\Microsoft\Windows\CurrentVersion\Themes\Personalize') then
    begin
      if Reg.ValueExists('SystemUsesLightTheme') then
        Result := (Reg.ReadInteger('SystemUsesLightTheme') = 1);
      Reg.CloseKey;
    end;
  finally
    Reg.Free;
  end;
end;

function GetSetupStrProp(hDevInfo: THandle; pData: PSPDevInfoData; const Key: TDevPropKey): UnicodeString;
var
  PropType, ReqSize: DWORD;
  Buf: TWideBuf;
begin
  Result := '';
  Buf := Default(TWideBuf);
  PropType := 0;
  ReqSize := 0;
  if SetupDiGetDevicePropertyW(hDevInfo, pData, Key, PropType, PByte(@Buf), SizeOf(Buf), @ReqSize, 0) then
    Result := UnicodeString(PWideChar(@Buf));
end;

function GetNodeStrProp(DevInst: DWORD; const Key: TDevPropKey): UnicodeString;
var
  PropType, BufSize: ULONG;
  Buf: TWideBuf;
begin
  Result := '';
  Buf := Default(TWideBuf);
  PropType := 0;
  BufSize := SizeOf(Buf);
  if CM_Get_DevNode_PropertyW(DevInst, Key, PropType, PByte(@Buf), BufSize, 0) = CR_SUCCESS then
    Result := UnicodeString(PWideChar(@Buf));
end;

function ExtractMacFromStr(const S: UnicodeString): UnicodeString;
var
  U, Sub: UnicodeString;
  P, I: Integer;
  Ok: Boolean;
begin
  Result := '';
  U := UpperCase(S);
  P := Pos('DEV_', U);
  if P > 0 then
  begin
    Sub := Copy(U, P + 4, 12);
    if Length(Sub) = 12 then
    begin
      Ok := True;
      for I := 1 to 12 do
        if not (((Sub[I] >= '0') and (Sub[I] <= '9')) or ((Sub[I] >= 'A') and (Sub[I] <= 'F'))) then
        begin
          Ok := False;
          Break;
        end;
      if Ok then
      begin
        Result := Sub;
        Exit;
      end;
    end;
  end;

  P := Pos('_C00000000', U);
  if P > 12 then
  begin
    Sub := Copy(U, P - 12, 12);
    Ok := True;
    for I := 1 to 12 do
      if not (((Sub[I] >= '0') and (Sub[I] <= '9')) or ((Sub[I] >= 'A') and (Sub[I] <= 'F'))) then
      begin
        Ok := False;
        Break;
      end;
    if Ok then
      Result := Sub;
  end;
end;

function GetBtUniqueKey(StartInst: DWORD; out RootInst: DWORD): UnicodeString;
var
  Cur, Par: DWORD;
  IdBuf: TWideBuf;
  IdStr, Mac, Slash: UnicodeString;
  Step: Integer;
begin
  RootInst := StartInst;
  Result := '';
  Cur := StartInst;
  Slash := WideChar(92);
  for Step := 1 to 6 do
  begin
    IdBuf := Default(TWideBuf);
    if CM_Get_Device_IDW(Cur, @IdBuf, 512, 0) = CR_SUCCESS then
    begin
      IdStr := UpperCase(UnicodeString(PWideChar(@IdBuf)));
      if Result = '' then
      begin
        Mac := ExtractMacFromStr(IdStr);
        if Mac <> '' then
          Result := 'MAC_' + Mac;
      end;
      if (Pos('BTHLE' + Slash + 'DEV_', IdStr) = 1) or (Pos('BTHENUM' + Slash + 'DEV_', IdStr) = 1) then
        RootInst := Cur;
    end;
    Par := 0;
    if CM_Get_Parent(Par, Cur, 0) <> CR_SUCCESS then Break;
    Cur := Par;
  end;

  if Result = '' then
    Result := 'NODE_' + UnicodeString(IntToStr(RootInst));
end;

procedure DetectDeviceType(const DevClass, DevName, HwIds: UnicodeString; CoD: DWORD; var BestIcon: WideChar; var BestPrio: Integer);
var
  UClass, UName, UHw: UnicodeString;
  MajorCoD, MinorCoD: DWORD;
begin
  UClass := UpperCase(DevClass);
  UName := UpperCase(DevName);
  UHw := UpperCase(HwIds);

  // 1. Геймпад / Контроллер Xbox (приоритет 4)
  if (UClass = 'XBOXCOMPOSITE') or
     (Pos('XBOX', UName) > 0) or (Pos('GAMEPAD', UName) > 0) or
     (Pos('CONTROLLER', UName) > 0) or (Pos('DUALSENSE', UName) > 0) or
     (Pos('03C4', UHw) > 0) then
  begin
    BestIcon := ICON_GAMEPAD;
    BestPrio := 4;
    Exit;
  end;

  if CoD <> 0 then
  begin
    MajorCoD := (CoD shr 8) and $1F;
    MinorCoD := (CoD shr 2) and $3F;
    if (MajorCoD = $05) and (((MinorCoD and $0F) = $01) or ((MinorCoD and $0F) = $02)) then
    begin
      BestIcon := ICON_GAMEPAD;
      BestPrio := 4;
      Exit;
    end;
  end;

  // 2. Мышь (приоритет 3)
  if BestPrio < 3 then
  begin
    if (UClass = 'MOUSE') or
       (Pos('MOUSE', UName) > 0) or (Pos('МЫШЬ', UName) > 0) or
       (Pos('03C2', UHw) > 0) then
    begin
      BestIcon := ICON_MOUSE;
      BestPrio := 3;
      Exit;
    end;

    if CoD <> 0 then
    begin
      MajorCoD := (CoD shr 8) and $1F;
      MinorCoD := (CoD shr 2) and $3F;
      if (MajorCoD = $05) and ((MinorCoD and $20) <> 0) then
      begin
        BestIcon := ICON_MOUSE;
        BestPrio := 3;
        Exit;
      end;
    end;
  end;

  // 3. Наушники / Гарнитура / Телефон (приоритет 2)
  if BestPrio < 2 then
  begin
    if (UClass = 'MEDIA') or (UClass = 'AUDIOENDPOINT') or
       (Pos('HEADSET', UName) > 0) or (Pos('HEADPHONE', UName) > 0) or
       (Pos('EARPHONE', UName) > 0) or (Pos('EARBUD', UName) > 0) or
       (Pos('BUDS', UName) > 0) or (Pos('PODS', UName) > 0) or
       (Pos('HANDS-FREE', UName) > 0) or (Pos('STEREO', UName) > 0) or
       (Pos('НАУШНИК', UName) > 0) or (Pos('ГАРНИТУР', UName) > 0) or
       (Pos('0000111E', UHw) > 0) or (Pos('0000110B', UHw) > 0) or
       (Pos('0841', UHw) > 0) or (Pos('0842', UHw) > 0) then
    begin
      BestIcon := ICON_HEADSET;
      BestPrio := 2;
      Exit;
    end;


    if (Pos('PHONE', UName) > 0) or (Pos('IPHONE', UName) > 0) or
       (Pos('GALAXY', UName) > 0) or (Pos('ANDROID', UName) > 0) then
    begin
      BestIcon := ICON_PHONE;
      BestPrio := 2;
      Exit;
    end;

    if CoD <> 0 then
    begin
      MajorCoD := (CoD shr 8) and $1F;
      if MajorCoD = $04 then
      begin
        BestIcon := ICON_HEADSET;
        BestPrio := 2;
        Exit;
      end;
      if MajorCoD = $02 then
      begin
        BestIcon := ICON_PHONE;
        BestPrio := 2;
        Exit;
      end;
    end;
  end;

  // 4. Клавиатура (приоритет 1)
  if BestPrio < 1 then
  begin
    if (UClass = 'KEYBOARD') or
       (Pos('KEYBOARD', UName) > 0) or (Pos('КЛАВИАТУР', UName) > 0) or
       (Pos('03C1', UHw) > 0) then
    begin
      BestIcon := ICON_KEYBOARD;
      BestPrio := 1;
      Exit;
    end;

    if CoD <> 0 then
    begin
      MajorCoD := (CoD shr 8) and $1F;
      MinorCoD := (CoD shr 2) and $3F;
      if (MajorCoD = $05) and ((MinorCoD and $10) <> 0) then
      begin
        BestIcon := ICON_KEYBOARD;
        BestPrio := 1;
        Exit;
      end;
    end;
  end;
end;

function CleanDeviceName(const S: UnicodeString): UnicodeString;
var
  P: Integer;
begin
  Result := Trim(S);
  P := Pos(' HANDS-FREE', UpperCase(Result));
  if P > 1 then Result := Trim(Copy(Result, 1, P - 1));
  P := Pos(' STEREO', UpperCase(Result));
  if P > 1 then Result := Trim(Copy(Result, 1, P - 1));
  P := Pos(' AVRC', UpperCase(Result));
  if P > 1 then Result := Trim(Copy(Result, 1, P - 1));
end;

function IsUsefulDeviceName(const S: UnicodeString): Boolean;
var
  U: UnicodeString;
begin
  U := UpperCase(Trim(S));
  Result := (U <> '') and
            (Pos('BTHLE', U) = 0) and
            (Pos('BTHENUM', U) = 0) and
            (Pos('SERVICE', U) = 0) and
            (Pos('HID', U) = 0) and
            (Pos('000018', U) = 0) and
            (Pos('000011', U) = 0);
end;

function RefreshBluetoothDevices: Boolean;
var
  hDevInfo: THandle;
  DevInfoData: TSPDevInfoData;
  Idx, PropType, ReqSize, Status, Problem, CoD, CurNode, ParentDev, RootDev: DWORD;
  BatLevel, IsConnByte: Byte;
  KeyBattery, KeyName, KeyFriendly, KeyClass, KeyHwId, KeyCoD, KeyConn: TDevPropKey;
  NewList: array of TBtDeviceItem;
  AllClass, AllName, AllHw, AllKey: array of UnicodeString;
  AllCoD, AllInst: array of DWORD;
  AllConn: array of Integer;
  Cnt, I, J, Level, DupIdx: Integer;
  DevKey, DevName, TmpName: UnicodeString;
  BestIcon: WideChar;
  BestPrio: Integer;
  NewTip: UnicodeString;
  HasConnTrue, HasConnFalse: Boolean;
begin
  Result := False;
  NewList := nil;
  AllClass := nil;
  AllName := nil;
  AllHw := nil;
  AllKey := nil;
  AllCoD := nil;
  AllInst := nil;
  AllConn := nil;
  RootDev := 0;

  hDevInfo := SetupDiGetClassDevsW(nil, nil, 0, DIGCF_PRESENT or DIGCF_ALLCLASSES);
  if hDevInfo = THandle(-1) then Exit;

  KeyBattery.fmtid  := StringToGUID('{104EA319-6EE2-4701-BD47-8DDBF425BBE5}'); KeyBattery.pid  := 2;
  KeyName.fmtid     := StringToGUID('{B725F130-47EF-101A-A5F1-02608C9EEBAC}'); KeyName.pid     := 10;
  KeyFriendly.fmtid := StringToGUID('{A45C254E-DF1C-4EFD-8020-67D146A850E0}'); KeyFriendly.pid := 14;
  KeyClass.fmtid    := StringToGUID('{A45C254E-DF1C-4EFD-8020-67D146A850E0}'); KeyClass.pid    := 9;
  KeyHwId.fmtid     := StringToGUID('{A45C254E-DF1C-4EFD-8020-67D146A850E0}'); KeyHwId.pid     := 3;
  KeyCoD.fmtid      := StringToGUID('{2BD67D8B-8BEB-48D5-87E0-6CDA3428040A}'); KeyCoD.pid      := 10;
  KeyConn.fmtid     := StringToGUID('{83DA6326-97A6-4088-9453-A1923F573B29}'); KeyConn.pid     := 15;

  try
    Cnt := 0;
    Idx := 0;
    DevInfoData := Default(TSPDevInfoData);
    DevInfoData.cbSize := SizeOf(TSPDevInfoData);
    while SetupDiEnumDeviceInfo(hDevInfo, Idx, @DevInfoData) do
    begin
      Inc(Idx);
      SetLength(AllClass, Cnt + 1);
      SetLength(AllName, Cnt + 1);
      SetLength(AllHw, Cnt + 1);
      SetLength(AllKey, Cnt + 1);
      SetLength(AllCoD, Cnt + 1);
      SetLength(AllInst, Cnt + 1);
      SetLength(AllConn, Cnt + 1);

      AllInst[Cnt] := DevInfoData.DevInst;
      AllKey[Cnt] := GetBtUniqueKey(DevInfoData.DevInst, RootDev);

      AllClass[Cnt] := GetSetupStrProp(hDevInfo, @DevInfoData, KeyClass);
      TmpName := GetSetupStrProp(hDevInfo, @DevInfoData, KeyFriendly);
      if TmpName = '' then
        TmpName := GetSetupStrProp(hDevInfo, @DevInfoData, KeyName);
      AllName[Cnt] := TmpName;
      AllHw[Cnt] := GetSetupStrProp(hDevInfo, @DevInfoData, KeyHwId);

      CoD := 0;
      PropType := 0;
      ReqSize := 0;
      if SetupDiGetDevicePropertyW(hDevInfo, @DevInfoData, KeyCoD, PropType, PByte(@CoD), SizeOf(CoD), @ReqSize, 0) then
        AllCoD[Cnt] := CoD
      else
        AllCoD[Cnt] := 0;

      PropType := 0;
      ReqSize := SizeOf(IsConnByte);
      IsConnByte := 0;
      if (CM_Get_DevNode_PropertyW(DevInfoData.DevInst, KeyConn, PropType, @IsConnByte, ReqSize, 0) = CR_SUCCESS) and
         (PropType = DEVPROP_TYPE_BOOLEAN) then
      begin
        if IsConnByte = DEVPROP_TRUE then
          AllConn[Cnt] := 1
        else
          AllConn[Cnt] := -1;
      end
      else
        AllConn[Cnt] := 0;

      Inc(Cnt);
    end;

    for I := 0 to Cnt - 1 do
    begin
      Status := 0;
      Problem := 0;
      if (CM_Get_DevNode_Status(Status, Problem, AllInst[I], 0) <> CR_SUCCESS) or
         ((Status and DN_STARTED) = 0) then
        Continue;

      PropType := 0;
      ReqSize := SizeOf(BatLevel);
      BatLevel := 0;
      if CM_Get_DevNode_PropertyW(AllInst[I], KeyBattery, PropType, @BatLevel, ReqSize, 0) = CR_SUCCESS then
      begin
        DevKey := AllKey[I];
        HasConnTrue := False;
        HasConnFalse := False;

        // Проверяем подключение по всем профилям устройства с тем же MAC / ключом
        for J := 0 to Cnt - 1 do
        begin
          if AllKey[J] = DevKey then
          begin
            if AllConn[J] = 1 then HasConnTrue := True;
            if AllConn[J] = -1 then HasConnFalse := True;
          end;
        end;

        if (not HasConnTrue) and HasConnFalse then
          Continue;

        DevName := '';
        if IsUsefulDeviceName(AllName[I]) then
          DevName := CleanDeviceName(AllName[I]);
        BestIcon := ICON_BLUETOOTH;
        BestPrio := 0;

        for J := 0 to Cnt - 1 do
        begin
          if AllKey[J] = DevKey then
          begin
            DetectDeviceType(AllClass[J], AllName[J], AllHw[J], AllCoD[J], BestIcon, BestPrio);
            if (DevName = '') and IsUsefulDeviceName(AllName[J]) then
              DevName := CleanDeviceName(AllName[J]);
          end;
        end;

        CurNode := AllInst[I];
        for Level := 1 to 5 do
        begin
          ParentDev := 0;
          if CM_Get_Parent(ParentDev, CurNode, 0) <> CR_SUCCESS then Break;
          CurNode := ParentDev;
          TmpName := GetNodeStrProp(CurNode, KeyFriendly);
          if TmpName = '' then TmpName := GetNodeStrProp(CurNode, KeyName);
          DetectDeviceType(GetNodeStrProp(CurNode, KeyClass), TmpName, GetNodeStrProp(CurNode, KeyHwId), 0, BestIcon, BestPrio);
          if (DevName = '') and IsUsefulDeviceName(TmpName) then
            DevName := CleanDeviceName(TmpName);
        end;

        if DevName = '' then DevName := 'Bluetooth Device';

        DupIdx := -1;
        for J := 0 to High(NewList) do
        begin
          if NewList[J].UniqueKey = DevKey then
          begin
            DupIdx := J;
            Break;
          end;
        end;

        if DupIdx >= 0 then
        begin
          if BestPrio > NewList[DupIdx].Priority then
          begin
            NewList[DupIdx].Icon := BestIcon;
            NewList[DupIdx].Priority := BestPrio;
          end;
          if (NewList[DupIdx].Name = 'Bluetooth Device') and (DevName <> 'Bluetooth Device') then
            NewList[DupIdx].Name := DevName;
        end
        else
        begin
          SetLength(NewList, Length(NewList) + 1);
          NewList[High(NewList)].Name := DevName;
          NewList[High(NewList)].Battery := BatLevel;
          NewList[High(NewList)].Icon := BestIcon;
          NewList[High(NewList)].Priority := BestPrio;
          NewList[High(NewList)].UniqueKey := DevKey;
        end;
      end;
    end;
  finally
    SetupDiDestroyDeviceInfoList(hDevInfo);
  end;

  NewTip := '';
  for I := 0 to High(NewList) do
  begin
    if NewTip <> '' then NewTip := NewTip + #13#10;
    NewTip := NewTip + NewList[I].Name + ' - ' + UnicodeString(IntToStr(NewList[I].Battery)) + '%';
  end;
  if NewTip = '' then
    NewTip := 'Нет подключенных Bluetooth-устройств';

  if (Length(NewList) <> Length(CachedDevices)) or (NewTip <> CachedTipText) then
    Result := True
  else
  begin
    for I := 0 to High(NewList) do
      if (NewList[I].Battery <> CachedDevices[I].Battery) or
         (NewList[I].Icon <> CachedDevices[I].Icon) or
         (NewList[I].Name <> CachedDevices[I].Name) then
      begin
        Result := True;
        Break;
      end;
  end;

  if Result then
  begin
    CachedDevices := NewList;
    CachedTipText := NewTip;
  end;
end;

function SendToolTipMsg(hWnd: HWND; Msg: UINT; wParam: WPARAM; const ti: TToolInfoW): LRESULT; stdcall; external 'user32.dll' name 'SendMessageW';

procedure UpdateToolTip(hWnd: HWND);
var
  ti: TToolInfoW;
  rc: TRect;
begin
  if FToolTipWnd = 0 then Exit;
  rc := Default(TRect);
  GetClientRect(hWnd, rc);
  ti := Default(TToolInfoW);
  ti.cbSize := SizeOf(TToolInfoW);
  ti.hwnd := hWnd;
  ti.uId := 1;
  ti.rcTool := rc;
  ti.lpszText := PWideChar(CachedTipText);
  SendToolTipMsg(FToolTipWnd, TTM_NEWTOOLRECTW, 0, ti);
  SendToolTipMsg(FToolTipWnd, TTM_UPDATETIPTEXTW, 0, ti);
end;

procedure DrawVerticalBatteryComposited(destDC: HDC; X, CenterY: Integer; Level: Byte; Color: COLORREF);
const
  W = 10;
  H = 18;
var
  bmi: BITMAPINFO;
  dibDC: HDC;
  dibBmp, oldBmp: HBITMAP;
  pBits: PDWORD;
  px, py, TopY, InnerH, FillH, FillTop: Integer;
  R, G, B, PixVal: DWORD;
  bf: TBlendFunc;
  IsPixel: Boolean;
begin
  if Level > 100 then Level := 100;

  bmi := Default(BITMAPINFO);
  bmi.bmiHeader.biSize := SizeOf(BITMAPINFOHEADER);
  bmi.bmiHeader.biWidth := W;
  bmi.bmiHeader.biHeight := -H;
  bmi.bmiHeader.biPlanes := 1;
  bmi.bmiHeader.biBitCount := 32;
  bmi.bmiHeader.biCompression := BI_RGB;

  pBits := nil;
  dibDC := CreateCompatibleDC(destDC);
  dibBmp := CreateDIBSection(dibDC, bmi, DIB_RGB_COLORS, Pointer(pBits), 0, 0);
  if (dibBmp = 0) or (pBits = nil) then
  begin
    if dibBmp <> 0 then DeleteObject(dibBmp);
    DeleteDC(dibDC);
    Exit;
  end;

  oldBmp := SelectObject(dibDC, dibBmp);

  R := GetRValue(Color);
  G := GetGValue(Color);
  B := GetBValue(Color);
  PixVal := ($FF shl 24) or (R shl 16) or (G shl 8) or B;

  InnerH := 12;
  FillH := (InnerH * Level + 50) div 100;
  if (Level > 0) and (FillH = 0) then FillH := 1;
  FillTop := 16 - FillH;

  for py := 0 to H - 1 do
  begin
    for px := 0 to W - 1 do
    begin
      IsPixel := False;
      if (py >= 0) and (py <= 1) and (px >= 3) and (px <= 6) then
        IsPixel := True
      else if ((py = 2) or (py = 17)) and (px >= 0) and (px <= 9) then
        IsPixel := True
      else if (py >= 3) and (py <= 16) and ((px = 0) or (px = 9)) then
        IsPixel := True
      else if (FillH > 0) and (py >= FillTop) and (py <= 15) and (px >= 2) and (px <= 7) then
        IsPixel := True;

      if IsPixel then
        pBits[py * W + px] := PixVal
      else
        pBits[py * W + px] := 0;
    end;
  end;

  TopY := CenterY - (H div 2);
  bf.BlendOp := AC_SRC_OVER;
  bf.BlendFlags := 0;
  bf.SourceConstantAlpha := 255;
  bf.AlphaFormat := AC_SRC_ALPHA;

  GdiAlphaBlend(destDC, X, TopY, W, H, dibDC, 0, 0, W, H, bf);

  SelectObject(dibDC, oldBmp);
  DeleteObject(dibBmp);
  DeleteDC(dibDC);
end;

procedure PaintToBuffer(hWnd: HWND; memDC: HDC; const rc: TRect);
var
  hTheme: THandle;
  opts: TDTTOpts;
  hIconFnt, hOldFnt: Windows.HFONT;
  BaseColor, BatColor: COLORREF;
  I, XPos, CenterY, TotalWidth, ItemGap: Integer;
  ItemRect, DrawRc: TRect;
  IconCh: WideChar;
  sz: TSize;
begin
  DrawThemeParentBackground(hWnd, memDC, @rc);

  if IsLightTheme then
    BaseColor := RGB(0, 0, 0)
  else
    BaseColor := RGB(255, 255, 255);

  hTheme := OpenThemeData(hWnd, 'TaskBar');
  hIconFnt := CreateFontW(-ICON_FONT_HEIGHT, 0, 0, 0, FW_NORMAL, 0, 0, 0, DEFAULT_CHARSET, 0, 0, CLEARTYPE_QUALITY, 0, 'Segoe MDL2 Assets');

  opts := Default(TDTTOpts);
  opts.dwSize := SizeOf(TDTTOpts);
  opts.dwFlags := DTT_TEXTCOLOR or DTT_COMPOSITED;

  CenterY := (rc.Top + rc.Bottom) div 2;
  hOldFnt := SelectObject(memDC, hIconFnt);
  sz := Default(TSize);
  ItemGap := 6;

  if Length(CachedDevices) = 0 then
  begin
    IconCh := ICON_BLUETOOTH;
    GetTextExtentPoint32W(memDC, @IconCh, 1, sz);
    XPos := rc.Right - sz.cx - 4;
    if XPos < rc.Left + 2 then XPos := rc.Left + 2;
    DrawRc := Rect(XPos, rc.Top, rc.Right, rc.Bottom);
    if hTheme <> 0 then
    begin
      opts.crText := BaseColor;
      DrawThemeTextEx(hTheme, memDC, 0, 0, @IconCh, 1, DT_LEFT or DT_VCENTER or DT_SINGLELINE, @DrawRc, opts);
    end
    else
    begin
      SetBkMode(memDC, TRANSPARENT);
      SetTextColor(memDC, BaseColor);
      DrawTextW(memDC, @IconCh, 1, DrawRc, DT_LEFT or DT_VCENTER or DT_SINGLELINE);
    end;
  end
  else
  begin
    // 1. Подсчитываем общую ширину всех активных устройств (иконка + 3px + батарейка 10px + отступ)
    TotalWidth := 0;
    for I := 0 to High(CachedDevices) do
    begin
      IconCh := CachedDevices[I].Icon;
      GetTextExtentPoint32W(memDC, @IconCh, 1, sz);
      TotalWidth := TotalWidth + sz.cx + 3 + 10;
      if I < High(CachedDevices) then
        TotalWidth := TotalWidth + ItemGap;
    end;

    // 2. Вычисляем начальную координату X для выравнивания по правому краю
    XPos := rc.Right - TotalWidth - 4;
    if XPos < rc.Left + 2 then
      XPos := rc.Left + 2;

    // 3. Отрисовываем устройства слева направо от вычисленной позиции
    for I := 0 to High(CachedDevices) do
    begin
      if XPos >= rc.Right - 2 then Break;

      if CachedDevices[I].Battery <= 20 then
        BatColor := RGB(255, 95, 95)
      else
        BatColor := BaseColor;

      IconCh := CachedDevices[I].Icon;
      GetTextExtentPoint32W(memDC, @IconCh, 1, sz);
      ItemRect := Rect(XPos, rc.Top, XPos + sz.cx + 2, rc.Bottom);

      if hTheme <> 0 then
      begin
        opts.crText := BaseColor;
        DrawThemeTextEx(hTheme, memDC, 0, 0, @IconCh, 1, DT_LEFT or DT_VCENTER or DT_SINGLELINE, @ItemRect, opts);
      end
      else
      begin
        SetBkMode(memDC, TRANSPARENT);
        SetTextColor(memDC, BaseColor);
        DrawTextW(memDC, @IconCh, 1, ItemRect, DT_LEFT or DT_VCENTER or DT_SINGLELINE);
      end;

      XPos := XPos + sz.cx + 3;
      DrawVerticalBatteryComposited(memDC, XPos, CenterY, CachedDevices[I].Battery, BatColor);
      XPos := XPos + 10 + ItemGap;
    end;
  end;

  SelectObject(memDC, hOldFnt);
  DeleteObject(hIconFnt);
  if hTheme <> 0 then CloseThemeData(hTheme);
end;

function BandWndProc(hWnd: HWND; Msg: UINT; wParam: WPARAM; lParam: LPARAM): LRESULT; stdcall;
var
  ps: PAINTSTRUCT;
  dc, memDC: Windows.HDC;
  memBmp, oldBmp: HBITMAP;
  rc: TRect;
  ti: TToolInfoW;
  defPos: Integer;
begin
  case Msg of
    WM_CREATE:
      begin
        RefreshBluetoothDevices;
        SetTimer(hWnd, 1, 10000, nil);
        defPos := Integer($80000000);
        FToolTipWnd := CreateWindowExW(WS_EX_TOPMOST, TOOLTIPS_CLASSW, nil,
          WS_POPUP or TTS_NOPREFIX or TTS_ALWAYSTIP,
          defPos, defPos, defPos, defPos,
          hWnd, 0, HInstance, nil);

        if FToolTipWnd <> 0 then
        begin
          SendMessageW(FToolTipWnd, TTM_SETMAXTIPWIDTH, 0, 300);
          rc := Default(TRect);
          GetClientRect(hWnd, rc);
          ti := Default(TToolInfoW);
          ti.cbSize := SizeOf(TToolInfoW);
          ti.uFlags := TTF_SUBCLASS;
          ti.hwnd := hWnd;
          ti.uId := 1;
          ti.rcTool := rc;
          ti.lpszText := PWideChar(CachedTipText);
          SendToolTipMsg(FToolTipWnd, TTM_ADDTOOLW, 0, ti);
        end;
        Result := 0;
      end;
    WM_SIZE:
      begin
        UpdateToolTip(hWnd);
        InvalidateRect(hWnd, nil, False);
        Result := 0;
      end;
    WM_TIMER:
      begin
        if RefreshBluetoothDevices then
        begin
          UpdateToolTip(hWnd);
          InvalidateRect(hWnd, nil, False);
        end;
        Result := 0;
      end;
    WM_ERASEBKGND:
      begin
        Result := 1;
      end;
    WM_PAINT:
      begin
        ps := Default(PAINTSTRUCT);
        dc := BeginPaint(hWnd, ps);
        rc := Default(TRect);
        GetClientRect(hWnd, rc);

        if (rc.Right > rc.Left) and (rc.Bottom > rc.Top) then
        begin
          memDC := CreateCompatibleDC(dc);
          memBmp := CreateCompatibleBitmap(dc, rc.Right - rc.Left, rc.Bottom - rc.Top);
          oldBmp := SelectObject(memDC, memBmp);

          PaintToBuffer(hWnd, memDC, rc);
          BitBlt(dc, 0, 0, rc.Right - rc.Left, rc.Bottom - rc.Top, memDC, 0, 0, SRCCOPY);

          SelectObject(memDC, oldBmp);
          DeleteObject(memBmp);
          DeleteDC(memDC);
        end;

        EndPaint(hWnd, ps);
        Result := 0;
      end;
    WM_DESTROY:
      begin
        KillTimer(hWnd, 1);
        if FToolTipWnd <> 0 then
        begin
          DestroyWindow(FToolTipWnd);
          FToolTipWnd := 0;
        end;
        Result := 0;
      end;
  else
    Result := DefWindowProcW(hWnd, Msg, wParam, lParam);
  end;
end;

{ TBtBatteryBand }

destructor TBtBatteryBand.Destroy;
begin
  if FWnd <> 0 then DestroyWindow(FWnd);
  inherited Destroy;
end;

procedure TBtBatteryBand.CreateBandWindow;
var
  wc: WNDCLASSW;
begin
  if FWnd <> 0 then Exit;
  wc := Default(WNDCLASSW);
  wc.lpfnWndProc := @BandWndProc;
  wc.hInstance := HInstance;
  wc.lpszClassName := 'LazarusBtBatteryBandClass';
  WinRegisterClassW(wc);

  FWnd := CreateWindowExW(0, 'LazarusBtBatteryBandClass', nil,
    WS_CHILD or WS_VISIBLE or WS_CLIPSIBLINGS,
    0, 0, BAND_ACTUAL_WIDTH, 30, FParentWnd, 0, HInstance, nil);
end;

function TBtBatteryBand.GetWindow(out wnd: HWND): HResult; stdcall;
begin
  wnd := FWnd;
  Result := S_OK;
end;

function TBtBatteryBand.ContextSensitiveHelp(fEnterMode: BOOL): HResult; stdcall;
begin
  if fEnterMode then ;
  Result := E_NOTIMPL;
end;

function TBtBatteryBand.ShowDW(fShow: BOOL): HResult; stdcall;
begin
  if FWnd <> 0 then
    if fShow then ShowWindow(FWnd, SW_SHOW) else ShowWindow(FWnd, SW_HIDE);
  Result := S_OK;
end;

function TBtBatteryBand.CloseDW(dwReserved: DWORD): HResult; stdcall;
begin
  if dwReserved <> 0 then ;
  if FWnd <> 0 then
  begin
    DestroyWindow(FWnd);
    FWnd := 0;
  end;
  Result := S_OK;
end;

function TBtBatteryBand.ResizeBorderDW(prcBorder: PRect; punkToolbarSite: IUnknown; fReserved: BOOL): HResult; stdcall;
begin
  if (prcBorder <> nil) or Assigned(punkToolbarSite) or fReserved then ;
  Result := E_NOTIMPL;
end;

function TBtBatteryBand.GetBandInfo(dwBandID, dwViewMode: DWORD; var pdbi: TDeskBandInfo): HResult; stdcall;
begin
  if (dwBandID <> 0) or (dwViewMode <> 0) then ;
  if (pdbi.dwMask and DBIM_MINSIZE) <> 0 then
  begin
    pdbi.ptMinSize.x := BAND_MIN_WIDTH;
    pdbi.ptMinSize.y := 30;
  end;
  if (pdbi.dwMask and DBIM_MAXSIZE) <> 0 then
  begin
    pdbi.ptMaxSize.x := -1;
    pdbi.ptMaxSize.y := 40;
  end;
  if (pdbi.dwMask and DBIM_ACTUAL) <> 0 then
  begin
    pdbi.ptActual.x := BAND_ACTUAL_WIDTH;
    pdbi.ptActual.y := 30;
  end;
  if (pdbi.dwMask and DBIM_TITLE) <> 0 then
    StringToWideChar('Battery Deskband', pdbi.wszTitle, 256);
  if (pdbi.dwMask and DBIM_MODEFLAGS) <> 0 then
    pdbi.dwModeFlags := DBIMF_NORMAL;

  Result := S_OK;
end;

function TBtBatteryBand.CanRenderComposited(out pfCanRenderComposited: BOOL): HResult; stdcall;
begin
  pfCanRenderComposited := True;
  Result := S_OK;
end;

function TBtBatteryBand.SetCompositionState(AEnabled: BOOL): HResult; stdcall;
begin
  FCompositionEnabled := AEnabled;
  Result := S_OK;
end;

function TBtBatteryBand.GetCompositionState(out pfCompositionEnabled: BOOL): HResult; stdcall;
begin
  pfCompositionEnabled := FCompositionEnabled;
  Result := S_OK;
end;

function TBtBatteryBand.SetSite(const pUnkSite: IUnknown): HResult; stdcall;
var
  OleWnd: IOleWindow;
begin
  FSite := pUnkSite;
  if Assigned(FSite) then
  begin
    if Succeeded(FSite.QueryInterface(IOleWindow, OleWnd)) then
    begin
      OleWnd.GetWindow(FParentWnd);
      CreateBandWindow;
    end;
  end
  else
  begin
    FParentWnd := 0;
    if FWnd <> 0 then DestroyWindow(FWnd);
  end;
  Result := S_OK;
end;

function TBtBatteryBand.GetSite(const riid: TIID; out site: IUnknown): HResult; stdcall;
begin
  if Assigned(FSite) then
    Result := FSite.QueryInterface(riid, site)
  else
  begin
    site := nil;
    Result := E_FAIL;
  end;
end;

function TBtBatteryBand.GetClassID(out classID: TCLSID): HResult; stdcall;
begin
  classID := CLSID_BtBatteryBand;
  Result := S_OK;
end;

function TBtBatteryBand.IsDirty: HResult; stdcall;
begin
  Result := S_FALSE;
end;

function TBtBatteryBand.Load(const stm: IStream): HResult; stdcall;
begin
  if Assigned(stm) then ;
  Result := S_OK;
end;

function TBtBatteryBand.Save(const stm: IStream; fClearDirty: BOOL): HResult; stdcall;
begin
  if Assigned(stm) or fClearDirty then ;
  Result := S_OK;
end;

function TBtBatteryBand.GetSizeMax(out cbSize: ULARGE_INTEGER): HResult; stdcall;
begin
  cbSize.QuadPart := 0;
  Result := S_OK;
end;

{ TBtBandFactory }

procedure TBtBandFactory.UpdateRegistry(Register: Boolean);
var
  Reg: TRegistry;
  ClsidStr, CatStr, KeyPath: string;
  Slash: string;
begin
  inherited UpdateRegistry(Register);
  Slash := Chr(92);
  ClsidStr := GUIDToString(CLSID_BtBatteryBand);
  CatStr := GUIDToString(CATID_DeskBand);
  KeyPath := 'CLSID' + Slash + ClsidStr + Slash + 'Implemented Categories' + Slash + CatStr;

  Reg := TRegistry.Create(KEY_ALL_ACCESS);
  try
    Reg.RootKey := HKEY_CLASSES_ROOT;
    if Register then
    begin
      if Reg.OpenKey(KeyPath, True) then
        Reg.CloseKey;
    end
    else
      Reg.DeleteKey(KeyPath);
  finally
    Reg.Free;
  end;
end;

exports
  DllGetClassObject,
  DllCanUnloadNow,
  DllRegisterServer,
  DllUnregisterServer;

{$R *.res}

begin
  TBtBandFactory.Create(ComServer, TBtBatteryBand, CLSID_BtBatteryBand,
    'BtBatteryBand', 'Battery Deskband', ciMultiInstance, tmApartment);
end.
