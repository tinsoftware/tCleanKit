unit tck_clip;

{ Bảng tạm (Clipboard): xem LOẠI / CỠ (không hiện nội dung trừ khi người dùng bấm), chẩn đoán "bảng tạm đang bị ứng dụng khác
  giữ" (Windows: GetOpenClipboardWindow → tiến trình → tên ứng dụng + cách sửa đúng), xoá bảng tạm / lịch sử bảng tạm (Win+V)
  CHỈ khi người dùng bấm. Không chạy nền theo dõi, không lưu lịch sử, không ghi nội dung ra nhật ký.
  - ClipPeek: nhẹ, KHÔNG mở bảng tạm (dùng cho khay màn hình lớn mỗi 30 giây – mở bảng tạm thường xuyên chính là một nguyên nhân gây lỗi).
  - ClipInspect: mở bảng tạm một lần để đo cỡ, nhận nội dung nhạy cảm (trình quản lý mật khẩu đánh dấu
    ExcludeClipboardContentFromMonitorProcessing / CanIncludeInClipboardHistory = 0 / x-kde-passwordManagerHint) → không bao giờ hiện.
  Linux: wl-paste / wl-copy (Wayland) hoặc xclip / xsel (X11); macOS: osascript / pbpaste. Không phụ thuộc LCL. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TClipKind = (ckEmpty, ckText, ckImage, ckFiles, ckOther, ckUnknown);

  TClipInfo = record
    Kind: TClipKind;
    Bytes: Int64;            // cỡ nội dung (0 = chưa đo)
    Chars: Integer;          // số ký tự (văn bản)
    ImgW, ImgH: Integer;     // ảnh
    Files: Integer;          // số tệp / thư mục đã sao chép
    Formats: Integer;        // số định dạng (Windows)
    Owner: string;           // ứng dụng đã chép vào (Windows: GetClipboardOwner)
    Sensitive: Boolean;      // nội dung nhạy cảm – không hiện
    Busy: Boolean;           // đang bị ứng dụng khác giữ (không mở được)
    HolderKey, Holder: string;   // ứng dụng đang giữ
    HolderPid: Integer;
    HolderOwn: Boolean;      // tiến trình của tài khoản đang dùng
    Remote: Boolean;         // phiên Remote Desktop
    Err: string;
  end;

  THistState = record
    Supported: Boolean;      // Windows 10 1809+
    Enabled: Boolean;        // Lịch sử bảng tạm (Win+V)
    Cloud: Boolean;          // đồng bộ giữa các thiết bị
    Policy: Boolean;         // bị chính sách nhóm tắt
  end;

function ClipPeek: TClipInfo;
function ClipInspect: TClipInfo;
{ nội dung văn bản (tối đa MaxChars) – chỉ gọi khi người dùng bấm "Hiện"; '' nếu nhạy cảm / không phải văn bản }
function ClipText(MaxChars: Integer): string;
function ClipClear(out Err: string): Boolean;
function ClipHistory: THistState;
function ClipHistoryClear(out Err: string): Boolean;
{ mở Cài đặt › Hệ thống › Bảng tạm }
function ClipOpenSettings: Boolean;
{ Remote Desktop: khởi động lại rdpclip.exe của phiên này (sửa lỗi chép / dán qua Remote Desktop) }
function RestartRdpclip(out Err: string): Boolean;
{ "Văn bản · 1.2 KB · 1 234 ký tự" }
function ClipSummary(const I: TClipInfo): string;
{ cách sửa khi Key đang giữ bảng tạm (đã dịch) }
function ClipHolderTip(const Key: string): string;
function ClipDemo: TClipInfo;

implementation

uses
  {$IFDEF WINDOWS}Windows, ShellApi, Registry,{$ENDIF}
  StrUtils, Math, Process, tck_sys, tck_i18n, tck_procs;

function ClipSummary(const I: TClipInfo): string;
begin
  case I.Kind of
    ckEmpty: Result := _('Trống');
    ckText:
      begin
        Result := _('Văn bản');
        if I.Bytes > 0 then
          Result := Result + ' · ' + HumanBytes(I.Bytes);
        if I.Chars > 0 then
          Result := Result + ' · ' + Format(_('%d ký tự'), [I.Chars]);
      end;
    ckImage:
      begin
        Result := _('Ảnh');
        if I.ImgW > 0 then
          Result := Result + Format(' %d×%d', [I.ImgW, I.ImgH]);   {noi18n}
        if I.Bytes > 0 then
          Result := Result + ' · ' + HumanBytes(I.Bytes);
      end;
    ckFiles: Result := Format(_('%d tệp / thư mục đã sao chép'), [I.Files]);
    ckOther: Result := _('Dữ liệu khác');
  else
    Result := _('Chưa đọc được');
  end;
  if I.Sensitive then
    Result := Result + ' · ' + _('nội dung nhạy cảm');
  if I.Owner <> '' then
    Result := Result + ' · ' + Format(_('từ %s'), [I.Owner]);
end;

function ClipHolderTip(const Key: string): string;
var
  k: string;
begin
  k := LowerCase(Key);
  if k = 'rdpclip' then   {noi18n}
    Result := _('Bảng tạm của Remote Desktop bị kẹt – bấm Khởi động lại rdpclip (trong phiên Remote Desktop).')
  else if AnsiStartsStr('ultraviewer', k) or AnsiStartsStr('teamviewer', k) or AnsiStartsStr('anydesk', k) or
    AnsiStartsStr('rustdesk', k) or AnsiStartsStr('chrome_remote', k) then   {noi18n}
    Result := _('Phần mềm điều khiển từ xa đang đồng bộ bảng tạm giữa hai máy – tắt đồng bộ bảng tạm trong ứng dụng, hoặc thoát khi không dùng.')
  else if AnsiStartsStr('unikey', k) or AnsiStartsStr('evkey', k) or AnsiStartsStr('openkey', k) then   {noi18n}
    Result := _('Bộ gõ tiếng Việt dùng bảng tạm để chuyển mã – đừng chuyển mã lúc đang chép; còn lỗi thì thoát rồi mở lại bộ gõ.')
  else if AnsiStartsStr('ditto', k) or AnsiStartsStr('clipclip', k) or AnsiStartsStr('clipboardfusion', k) or
    AnsiStartsStr('copyq', k) then   {noi18n}
    Result := _('Trình quản lý bảng tạm đang đọc bảng tạm – thoát hoặc khởi động lại ứng dụng đó.')
  else if AnsiStartsStr('excel', k) or AnsiStartsStr('winword', k) or AnsiStartsStr('powerpnt', k) then   {noi18n}
    Result := _('Office đang chép vùng dữ liệu lớn, hoặc bảng Clipboard của Office đang mở – chờ xong / đóng bảng Clipboard, chép vùng nhỏ hơn.')
  else if Key <> '' then
    Result := _('Ứng dụng này giữ bảng tạm mà chưa nhả – thường do đang treo. Thoát hẳn rồi mở lại ứng dụng đó.')
  else
    Result := _('Bảng tạm vừa bị giữ trong chốc lát – thử lại. Lặp lại nhiều lần: xem ứng dụng điều khiển từ xa, bộ gõ, trình quản lý bảng tạm đang chạy.');
end;

function ClipDemo: TClipInfo;
begin
  Result := Default(TClipInfo);
  Result.Kind := ckText;
  Result.Bytes := 1260;
  Result.Chars := 612;
  Result.Formats := 9;
  Result.Owner := 'Microsoft Excel';   {noi18n}
  Result.Busy := True;
  Result.HolderKey := 'ultraviewer_desktop';   {noi18n}
  Result.Holder := 'UltraViewer';   {noi18n}
  Result.HolderPid := 4312;
  Result.HolderOwn := True;
end;

{ ====================================================================== Windows }
{$IFDEF WINDOWS}
type
  TBmpHead = packed record
    biSize: DWORD;
    biWidth, biHeight: LongInt;
  end;
  PBmpHead = ^TBmpHead;

const
  SM_REMOTESESSION_ = $1000;

function TckOpenClipWnd: HWND; stdcall; external 'user32.dll' name 'GetOpenClipboardWindow';
function TckClipOwner: HWND; stdcall; external 'user32.dll' name 'GetClipboardOwner';
function TckCountFormats: Integer; stdcall; external 'user32.dll' name 'CountClipboardFormats';
function TckFmtAvail(F: UINT): BOOL; stdcall; external 'user32.dll' name 'IsClipboardFormatAvailable';

var
  FmtExclude, FmtHistory, FmtIgnore: UINT;

procedure InitFormats;
begin
  if FmtExclude <> 0 then
    Exit;
  FmtExclude := RegisterClipboardFormatW('ExcludeClipboardContentFromMonitorProcessing');   {noi18n}
  FmtHistory := RegisterClipboardFormatW('CanIncludeInClipboardHistory');   {noi18n}
  FmtIgnore := RegisterClipboardFormatW('Clipboard Viewer Ignore');   {noi18n}
end;

function WndApp(W: HWND; out Key, Name: string; out Pid: Integer; out Own: Boolean): Boolean;
var
  p: DWORD;
  exe: string;
begin
  Key := '';
  Name := '';
  Pid := 0;
  Own := False;
  Result := False;
  if W = 0 then
    Exit;
  p := 0;
  GetWindowThreadProcessId(W, @p);
  Pid := p;
  Result := PidApp(Pid, Key, Name, exe, Own);
end;

procedure PeekKind(var I: TClipInfo);
begin
  InitFormats;
  I.Formats := TckCountFormats;
  if I.Formats = 0 then
    I.Kind := ckEmpty
  else if TckFmtAvail(CF_HDROP) then
    I.Kind := ckFiles
  else if TckFmtAvail(CF_UNICODETEXT) or TckFmtAvail(CF_TEXT) then
    I.Kind := ckText
  else if TckFmtAvail(CF_DIB) or TckFmtAvail(CF_BITMAP) or TckFmtAvail(17 { CF_DIBV5 }) then
    I.Kind := ckImage
  else
    I.Kind := ckOther;
  I.Sensitive := TckFmtAvail(FmtExclude) or TckFmtAvail(FmtIgnore);
  I.Remote := GetSystemMetrics(SM_REMOTESESSION_) <> 0;
end;

procedure PeekHolder(var I: TClipInfo);
var
  w: HWND;
begin
  w := TckOpenClipWnd;
  if w <> 0 then
  begin
    I.Busy := True;
    WndApp(w, I.HolderKey, I.Holder, I.HolderPid, I.HolderOwn);
    if (I.HolderPid = Integer(GetCurrentProcessId)) then
    begin
      I.Busy := False;   // chính tCleanKit (đang đọc)
      I.Holder := '';
      I.HolderKey := '';
    end;
  end;
end;

function ClipPeek: TClipInfo;
var
  k, n: string;
  p: Integer;
  o: Boolean;
begin
  Result := Default(TClipInfo);
  PeekKind(Result);
  PeekHolder(Result);
  if WndApp(TckClipOwner, k, n, p, o) then
    Result.Owner := n;
end;

function TryOpen: Boolean;
var
  i: Integer;
begin
  for i := 1 to 6 do
  begin
    if OpenClipboard(0) then
      Exit(True);
    Sleep(60);
  end;
  Result := False;
end;

function ClipInspect: TClipInfo;
var
  h: THandle;
  p: Pointer;
  k, n: string;
  pid: Integer;
  o: Boolean;
begin
  Result := Default(TClipInfo);
  PeekKind(Result);
  if WndApp(TckClipOwner, k, n, pid, o) then
    Result.Owner := n;
  if not TryOpen then
  begin
    Result.Busy := True;
    PeekHolder(Result);
    Result.Busy := True;
    Exit;
  end;
  try
    // trình quản lý mật khẩu: CanIncludeInClipboardHistory = 0
    if TckFmtAvail(FmtHistory) then
    begin
      h := GetClipboardData(FmtHistory);
      if h <> 0 then
      begin
        p := GlobalLock(h);
        if (p <> nil) and (GlobalSize(h) >= 4) and (PDWORD(p)^ = 0) then
          Result.Sensitive := True;
        GlobalUnlock(h);
      end;
    end;
    case Result.Kind of
      ckText:
        begin
          h := GetClipboardData(CF_UNICODETEXT);
          if h <> 0 then
          begin
            Result.Bytes := GlobalSize(h);
            p := GlobalLock(h);
            if p <> nil then
              Result.Chars := StrLen(PWideChar(p));
            GlobalUnlock(h);
          end;
        end;
      ckImage:
        begin
          h := GetClipboardData(CF_DIB);
          if h <> 0 then
          begin
            Result.Bytes := GlobalSize(h);
            p := GlobalLock(h);
            if p <> nil then
            begin
              Result.ImgW := PBmpHead(p)^.biWidth;
              Result.ImgH := Abs(PBmpHead(p)^.biHeight);
            end;
            GlobalUnlock(h);
          end;
        end;
      ckFiles:
        begin
          h := GetClipboardData(CF_HDROP);
          if h <> 0 then
            Result.Files := DragQueryFileW(HDROP(h), $FFFFFFFF, nil, 0);
        end;
    end;
  finally
    CloseClipboard;
  end;
end;

function ClipText(MaxChars: Integer): string;
var
  h: THandle;
  p: PWideChar;
  w: UnicodeString;
  i: TClipInfo;
begin
  Result := '';
  i := ClipInspect;
  if i.Sensitive or (i.Kind <> ckText) or i.Busy then
    Exit;
  if not TryOpen then
    Exit;
  try
    h := GetClipboardData(CF_UNICODETEXT);
    if h = 0 then
      Exit;
    p := GlobalLock(h);
    if p <> nil then
    begin
      SetString(w, p, Min(StrLen(p), MaxChars));
      Result := UTF8Encode(w);
    end;
    GlobalUnlock(h);
  finally
    CloseClipboard;
  end;
end;

function ClipClear(out Err: string): Boolean;
begin
  Err := '';
  Result := TryOpen;
  if not Result then
  begin
    Err := _('Bảng tạm đang bị ứng dụng khác giữ – xem phần Chẩn đoán.');
    Exit;
  end;
  try
    Result := EmptyClipboard;
    if not Result then
      Err := SysErrorMessage(GetLastError);
  finally
    CloseClipboard;
  end;
end;

function ClipHistory: THistState;
var
  r: TRegistry;
begin
  Result := Default(THistState);
  Result.Supported := Win32BuildNumber >= 17763;
  r := TRegistry.Create(KEY_READ);
  try
    r.RootKey := HKEY_CURRENT_USER;
    if r.OpenKeyReadOnly('Software\Microsoft\Clipboard') then   {noi18n}
    begin
      if r.ValueExists('EnableClipboardHistory') then   {noi18n}
        Result.Enabled := r.ReadInteger('EnableClipboardHistory') <> 0;   {noi18n}
      if r.ValueExists('EnableCloudClipboard') then   {noi18n}
        Result.Cloud := r.ReadInteger('EnableCloudClipboard') <> 0;   {noi18n}
      r.CloseKey;
    end;
    r.RootKey := HKEY_LOCAL_MACHINE;
    if r.OpenKeyReadOnly('SOFTWARE\Policies\Microsoft\Windows\System') then   {noi18n}
    begin
      if r.ValueExists('AllowClipboardHistory') and (r.ReadInteger('AllowClipboardHistory') = 0) then   {noi18n}
      begin
        Result.Policy := True;
        Result.Enabled := False;
      end;
      r.CloseKey;
    end;
  finally
    r.Free;
  end;
end;

function ClipHistoryClear(out Err: string): Boolean;
var
  o: string;
begin
  Err := '';
  // API chính thức của Windows (WinRT) – giống Cài đặt › Hệ thống › Bảng tạm › Xoá; mục đã ghim vẫn giữ
  Result := (RunCapture('powershell.exe', ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-Command',
    '[void][Windows.ApplicationModel.DataTransfer.Clipboard,Windows.ApplicationModel.DataTransfer,ContentType=WindowsRuntime];' +
    'if ([Windows.ApplicationModel.DataTransfer.Clipboard]::ClearHistory()) { "OK" } else { "FAIL" }'], o, 30000) = 0) and
    (Pos('OK', o) > 0);   {noi18n}
  if not Result then
    Err := Trim(o);
end;

function ClipOpenSettings: Boolean;
begin
  Result := ShellExecuteW(0, 'open', 'ms-settings:clipboard', nil, nil, SW_SHOWNORMAL) > 32;   {noi18n}
end;

function RestartRdpclip(out Err: string): Boolean;
var
  a: TRunApps;
  r: TRunApp;
  left: Integer;
  p: TProcess;
begin
  Err := '';
  Result := False;
  if GetSystemMetrics(SM_REMOTESESSION_) = 0 then
  begin
    Err := _('Máy này không ở trong phiên Remote Desktop.');
    Exit;
  end;
  a := ListRunning(200);
  for r in a do
    if (r.Key = 'rdpclip') and r.Own then   {noi18n}
      EndApp(r, True, 3000, left, Err);
  p := TProcess.Create(nil);
  try
    p.Executable := 'rdpclip.exe';   {noi18n}
    p.Options := [];
    try
      p.Execute;
      Result := True;
    except
      on e: Exception do
        Err := e.Message;
    end;
  finally
    p.Free;
  end;
end;

{ ====================================================================== Linux / macOS }
{$ELSE}

function HasTool(const N: string): string;
begin
  Result := ExeSearch(N, GetEnvironmentVariable('PATH'));
end;

function Wayland: Boolean;
begin
  Result := (GetEnvironmentVariable('WAYLAND_DISPLAY') <> '') and (HasTool('wl-paste') <> '');   {noi18n}
end;

{ danh sách kiểu dữ liệu (MIME / target) }
function Targets(out L: TStringArray): Boolean;
var
  o: string;
  rc: Integer;
begin
  L := nil;
  rc := -1;
  {$IFDEF DARWIN}
  rc := RunCapture('/usr/bin/osascript', ['-e', 'clipboard info'], o, 3000);   {noi18n}
  if rc = 0 then
    L := o.Replace('«', '').Replace('»', '').Split([',']);
  {$ELSE}
  if Wayland then
    rc := RunCapture('wl-paste', ['--list-types'], o, 3000)   {noi18n}
  else if HasTool('xclip') <> '' then   {noi18n}
    rc := RunCapture('xclip', ['-selection', 'clipboard', '-t', 'TARGETS', '-o'], o, 3000);   {noi18n}
  if rc = 0 then
    L := o.Split([#10]);
  {$ENDIF}
  Result := rc = 0;
end;

function ClipPeek: TClipInfo;
var
  L: TStringArray;
  t, x: string;
begin
  Result := Default(TClipInfo);
  if not Targets(L) then
  begin
    Result.Kind := ckUnknown;
    Exit;
  end;
  t := LowerCase(string.Join(' ', L));
  for x in L do
    if Trim(x) <> '' then
      Inc(Result.Formats);
  if Result.Formats = 0 then
    Result.Kind := ckEmpty
  else if (Pos('uri-list', t) > 0) or (Pos('furl', t) > 0) or (Pos('gnome-copied-files', t) > 0) then   {noi18n}
    Result.Kind := ckFiles
  else if (Pos('text', t) > 0) or (Pos('utf8', t) > 0) or (Pos('string', t) > 0) then   {noi18n}
    Result.Kind := ckText
  else if (Pos('image', t) > 0) or (Pos('png', t) > 0) or (Pos('tiff', t) > 0) then   {noi18n}
    Result.Kind := ckImage
  else
    Result.Kind := ckOther;
  Result.Sensitive := Pos('passwordmanagerhint', t) > 0;   {noi18n}
end;

function ReadClipText(out S: string): Boolean;
begin
  {$IFDEF DARWIN}
  Result := RunCapture('/usr/bin/pbpaste', [], S, 3000) = 0;   {noi18n}
  {$ELSE}
  if Wayland then
    Result := RunCapture('wl-paste', ['-n', '-t', 'text'], S, 3000) = 0   {noi18n}
  else
    Result := (HasTool('xclip') <> '') and (RunCapture('xclip', ['-selection', 'clipboard', '-o'], S, 3000) = 0);   {noi18n}
  {$ENDIF}
end;

function ClipInspect: TClipInfo;
var
  s: string;
  u: UnicodeString;
begin
  Result := ClipPeek;
  if (Result.Kind = ckText) and ReadClipText(s) then
  begin
    Result.Bytes := Length(s);
    u := UTF8Decode(s);
    Result.Chars := Length(u);
    s := '';
  end;
end;

function ClipText(MaxChars: Integer): string;
var
  i: TClipInfo;
  u: UnicodeString;
begin
  Result := '';
  i := ClipPeek;
  if i.Sensitive or (i.Kind <> ckText) then
    Exit;
  if ReadClipText(Result) then
  begin
    u := UTF8Decode(Result);
    if Length(u) > MaxChars then
      Result := UTF8Encode(Copy(u, 1, MaxChars));
  end;
end;

function ClipClear(out Err: string): Boolean;
var
  o: string;
begin
  Err := '';
  {$IFDEF DARWIN}
  Result := RunCapture('/usr/bin/osascript', ['-e', 'set the clipboard to ""'], o, 5000) = 0;   {noi18n}
  {$ELSE}
  if Wayland and (HasTool('wl-copy') <> '') then   {noi18n}
    Result := RunCapture('wl-copy', ['--clear'], o, 5000) = 0   {noi18n}
  else if HasTool('xsel') <> '' then   {noi18n}
    Result := RunCapture('xsel', ['--clipboard', '--clear'], o, 5000) = 0   {noi18n}
  else if HasTool('xclip') <> '' then   {noi18n}
    Result := RunCapture('/bin/sh', ['-c', 'xclip -selection clipboard -i /dev/null'], o, 5000) = 0   {noi18n}
  else
  begin
    Result := False;
    o := _('Cần wl-clipboard (Wayland) hoặc xclip / xsel (X11).');
  end;
  {$ENDIF}
  if not Result then
    Err := Trim(o);
end;

function ClipHistory: THistState;
begin
  Result := Default(THistState);
end;

function ClipHistoryClear(out Err: string): Boolean;
begin
  Err := _('Chỉ có trên Windows.');
  Result := False;
end;

function ClipOpenSettings: Boolean;
begin
  Result := False;
end;

function RestartRdpclip(out Err: string): Boolean;
begin
  Err := _('Chỉ có trên Windows.');
  Result := False;
end;
{$ENDIF}

end.
