unit tck_procs;

{ Thời gian hoạt động, RAM, ứng dụng đang chạy (Phần mềm › Đang chạy) – CHỈ ĐỌC, trừ hai việc chỉ làm khi người dùng bấm:
  - EndApp: kết thúc tác vụ của MỘT ứng dụng (mọi tiến trình của nó) – chỉ tiến trình của tài khoản đang dùng, không bao giờ
    tiến trình hệ thống (CRITICAL). Lần 1 nhẹ nhàng (Windows: WM_CLOSE cửa sổ; Linux / macOS: SIGTERM) để ứng dụng tự hỏi lưu;
    còn chạy thì giao diện hỏi lại mới buộc kết thúc (TerminateProcess / SIGKILL).
  - RestartComputer: khởi động lại như nút Restart của hệ điều hành (Windows `shutdown /r /t 0` – ứng dụng vẫn được hỏi lưu).
  Không "giải phóng RAM" (EmptyWorkingSet…) – đó là thủ thuật làm đẹp số, máy chậm hơn sau đó.
  Bộ nhớ mỗi tiến trình là ước tính gần "bộ nhớ riêng" của Trình quản lý tác vụ: Windows min(WorkingSet, PrivateUsage),
  Linux RssAnon + RssShmem, macOS RSS. CPU đo 2 lần cách nhau SampleMs. Không phụ thuộc LCL. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TRunApp = record
    Key: string;               // tên tệp chạy viết thường, không đuôi .exe – khoá gộp
    Name: string;              // tên hiển thị (FileDescription / tên tệp)
    Exe: string;               // đường dẫn tệp chạy ('' = không đọc được)
    Pids: array of Integer;
    Mem: Int64;                // byte (ước tính)
    Cpu: Double;               // % toàn máy
    Own: Boolean;              // mọi tiến trình thuộc tài khoản đang dùng
    Critical: Boolean;         // tiến trình hệ thống – không cho kết thúc
    Startup: Boolean;          // có trong Khởi động cùng máy (giao diện gắn)
    Tip: string;               // lời khuyên (đã dịch)
  end;
  TRunApps = array of TRunApp;

{ giây kể từ lần khởi động (Windows: như "Thời gian hoạt động" của Trình quản lý tác vụ – Khởi động nhanh không đặt lại) }
function SysUptime: Int64;
{ "20 ngày 18 giờ" / "3 giờ 5 phút" / "12 phút" }
function UptimeText(Secs: Int64): string;
{ có bản cập nhật đang chờ khởi động lại (đọc registry / tệp đánh dấu, chỉ đọc); Why = nguồn }
function RebootPending(out Why: string): Boolean;
{ RAM: tổng / còn trống (byte); False nếu không đọc được }
function MemInfo(out Total, Avail: Int64): Boolean;
{ ứng dụng đang chạy, gộp theo tệp chạy, xếp theo bộ nhớ giảm dần }
function ListRunning(SampleMs: Integer): TRunApps;
{ gắn Tip theo tên + mức dùng; Startup phải gắn trước }
procedure AdviseRunning(var A: TRunApps);
{ kết thúc tác vụ; Force = buộc. Trả True nếu không còn tiến trình nào chạy; StillRunning = số còn lại }
function EndApp(const A: TRunApp; Force: Boolean; WaitMs: Integer; out StillRunning: Integer; out Err: string): Boolean;
{ khởi động lại máy (người dùng đã xác nhận) }
function RestartComputer(out Err: string): Boolean;
{ ứng dụng của một tiến trình: Key (tên tệp chạy viết thường, không .exe), Name (tên hiển thị), Exe; Own = của tài khoản đang dùng }
function PidApp(Pid: Integer; out Key, Name, Exe: string; out Own: Boolean): Boolean;
{ mở trình quản lý tác vụ của hệ điều hành }
function OpenTaskManager: Boolean;

const
  UPTIME_WARN_DAYS = 7;
  RAM_WARN_PCT = 85;

implementation

uses
  {$IFDEF WINDOWS}Windows, Registry,{$ELSE}BaseUnix, Unix,{$ENDIF}
  StrUtils, Math, DateUtils, Process, tck_sys, tck_i18n;

function Launch(const Exe: string): Boolean;
var
  p: TProcess;
begin
  Result := False;
  p := TProcess.Create(nil);
  try
    p.Executable := Exe;
    p.Options := [];
    try
      p.Execute;
      Result := True;
    except
      Result := False;
    end;
  finally
    p.Free;
  end;
end;

procedure SortRun(var A: TRunApps);
var
  i, j: Integer;
  t: TRunApp;
begin
  for i := 1 to High(A) do
  begin
    t := A[i];
    j := i - 1;
    while (j >= 0) and (A[j].Mem < t.Mem) do
    begin
      A[j + 1] := A[j];
      Dec(j);
    end;
    A[j + 1] := t;
  end;
end;

const
  {$IFDEF WINDOWS}
  CRITICAL: array[0..33] of string = ('system', 'idle', 'registry', 'smss', 'csrss', 'wininit', 'winlogon', 'services',
    'lsass', 'lsaiso', 'svchost', 'dwm', 'explorer', 'fontdrvhost', 'sihost', 'ctfmon', 'taskhostw', 'searchhost',
    'startmenuexperiencehost', 'shellexperiencehost', 'textinputhost', 'securityhealthsystray', 'securityhealthservice',
    'msmpeng', 'nissrv', 'mpdefendercoreservice', 'audiodg', 'conhost', 'dllhost', 'spoolsv', 'memory compression',
    'runtimebroker', 'tcleankit', 'tcleankit-cli');   {noi18n}
  {$ELSE}
  CRITICAL: array[0..33] of string = ('systemd', 'init', 'xorg', 'xwayland', 'gnome-shell', 'plasmashell', 'kwin_x11',
    'kwin_wayland', 'pulseaudio', 'pipewire', 'pipewire-pulse', 'wireplumber', 'dbus-daemon', 'dbus-broker', 'gnome-session-binary',
    'xfwm4', 'xfce4-panel', 'xfce4-session', 'lightdm', 'gdm', 'sddm', 'ksmserver', 'kded5', 'kded6', 'windowserver', 'finder',
    'dock', 'loginwindow', 'systemuiserver', 'controlcenter', 'launchd', 'kernel_task', 'tcleankit', 'tcleankit-cli');   {noi18n}
  {$ENDIF}

function IsCritical(const Key: string): Boolean;
var
  c: string;
begin
  for c in CRITICAL do
    if Key = c then
      Exit(True);
  Result := False;
end;

function UptimeText(Secs: Int64): string;
var
  d, h, m: Int64;
begin
  d := Secs div 86400;
  h := (Secs mod 86400) div 3600;
  m := (Secs mod 3600) div 60;
  if d > 0 then
    Result := Format(_('%d ngày %d giờ'), [d, h])
  else if h > 0 then
    Result := Format(_('%d giờ %d phút'), [h, m])
  else
    Result := Format(_('%d phút'), [m]);
end;

{ ====================================================================== Windows }
{$IFDEF WINDOWS}
type
  TMemStatusEx = record
    dwLength, dwMemoryLoad: DWORD;
    ullTotalPhys, ullAvailPhys, ullTotalPageFile, ullAvailPageFile, ullTotalVirtual, ullAvailVirtual,
      ullAvailExtendedVirtual: QWord;
  end;
  TProcEntry32W = record
    dwSize, cntUsage, th32ProcessID: DWORD;
    th32DefaultHeapID: ULONG_PTR;
    th32ModuleID, cntThreads, th32ParentProcessID: DWORD;
    pcPriClassBase: LONG;
    dwFlags: DWORD;
    szExeFile: array[0..MAX_PATH - 1] of WideChar;
  end;
  TProcMemEx = record
    cb, PageFaultCount: DWORD;
    PeakWorkingSetSize, WorkingSetSize, QuotaPeakPagedPoolUsage, QuotaPagedPoolUsage, QuotaPeakNonPagedPoolUsage,
      QuotaNonPagedPoolUsage, PagefileUsage, PeakPagefileUsage, PrivateUsage: SIZE_T;
  end;

const
  TH32CS_SNAPPROCESS = $00000002;
  PROC_QUERY_LIMITED = $1000;

function TckGlobalMemoryStatusEx(var M: TMemStatusEx): BOOL; stdcall; external 'kernel32.dll' name 'GlobalMemoryStatusEx';
function TckSnapshot(Flags, Pid: DWORD): THandle; stdcall; external 'kernel32.dll' name 'CreateToolhelp32Snapshot';
function TckProcFirst(H: THandle; var E: TProcEntry32W): BOOL; stdcall; external 'kernel32.dll' name 'Process32FirstW';
function TckProcNext(H: THandle; var E: TProcEntry32W): BOOL; stdcall; external 'kernel32.dll' name 'Process32NextW';
function TckProcMem(H: THandle; var M: TProcMemEx; cb: DWORD): BOOL; stdcall; external 'kernel32.dll' name 'K32GetProcessMemoryInfo';
function TckImageName(H: THandle; Flags: DWORD; Buf: PWideChar; var Size: DWORD): BOOL; stdcall;
  external 'kernel32.dll' name 'QueryFullProcessImageNameW';
function TckEqualSid(A, B: Pointer): BOOL; stdcall; external 'advapi32.dll' name 'EqualSid';
function TckVerSize(F: PWideChar; var H: DWORD): DWORD; stdcall; external 'version.dll' name 'GetFileVersionInfoSizeW';
function TckVerInfo(F: PWideChar; H, Len: DWORD; Data: Pointer): BOOL; stdcall; external 'version.dll' name 'GetFileVersionInfoW';
function TckVerQuery(Block: Pointer; Sub: PWideChar; var Buf: Pointer; var Len: UINT): BOOL; stdcall;
  external 'version.dll' name 'VerQueryValueW';

function SysUptime: Int64;
begin
  Result := Int64(GetTickCount64 div 1000);
end;

function RebootPending(out Why: string): Boolean;
var
  r: TRegistry;
begin
  Why := '';
  r := TRegistry.Create(KEY_READ or KEY_WOW64_64KEY);
  try
    r.RootKey := HKEY_LOCAL_MACHINE;
    if r.KeyExists('SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') then   {noi18n}
      Why := 'Windows Update'   {noi18n}
    else if r.KeyExists('SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') then   {noi18n}
      Why := _('cập nhật thành phần Windows');
  finally
    r.Free;
  end;
  Result := Why <> '';
end;

function MemInfo(out Total, Avail: Int64): Boolean;
var
  m: TMemStatusEx;
begin
  FillChar(m, SizeOf(m), 0);
  m.dwLength := SizeOf(m);
  Result := TckGlobalMemoryStatusEx(m);
  Total := Int64(m.ullTotalPhys);
  Avail := Int64(m.ullAvailPhys);
end;

var
  GDesc: TStringList = nil;   // đường dẫn → FileDescription

function FileDescription(const Path: string): string;
type
  TLangCp = packed record
    Lang, Cp: Word;
  end;
  PLangCp = ^TLangCp;
var
  h, n: DWORD;
  buf: array of Byte;
  p: Pointer;
  l: UINT;
  w: UnicodeString;
  k: Integer;
begin
  Result := '';
  if Path = '' then
    Exit;
  if GDesc = nil then
  begin
    GDesc := TStringList.Create;
    GDesc.Sorted := True;
  end;
  k := GDesc.IndexOfName(Path);
  if k >= 0 then
    Exit(GDesc.ValueFromIndex[k]);
  w := UnicodeString(Path);
  h := 0;
  n := TckVerSize(PWideChar(w), h);
  if n > 0 then
  begin
    SetLength(buf, n);
    if TckVerInfo(PWideChar(w), 0, n, @buf[0]) then
    begin
      p := nil;
      l := 0;
      if TckVerQuery(@buf[0], '\VarFileInfo\Translation', p, l) and (l >= 4) then   {noi18n}
      begin
        w := UnicodeString(Format('\StringFileInfo\%.4x%.4x\FileDescription', [PLangCp(p)^.Lang, PLangCp(p)^.Cp]));   {noi18n}
        p := nil;
        if TckVerQuery(@buf[0], PWideChar(w), p, l) and (l > 1) then
          Result := Trim(UTF8Encode(UnicodeString(PWideChar(p))));
      end;
    end;
  end;
  GDesc.Values[Path] := Result;
end;

function OwnSid(out Buf: TBytes): Pointer;
var
  tok: THandle;
  n: DWORD;
begin
  Result := nil;
  Buf := nil;
  if not OpenProcessToken(GetCurrentProcess, TOKEN_QUERY, tok) then
    Exit;
  try
    n := 0;
    GetTokenInformation(tok, TokenUser, nil, 0, n);
    if n = 0 then
      Exit;
    SetLength(Buf, n);
    if GetTokenInformation(tok, TokenUser, @Buf[0], n, n) then
      Result := PSIDAndAttributes(@Buf[0])^.Sid;
  finally
    CloseHandle(tok);
  end;
end;

function SameUser(H: THandle; Mine: Pointer): Boolean;
var
  tok: THandle;
  n: DWORD;
  buf: TBytes;
begin
  Result := False;
  if (Mine = nil) or not OpenProcessToken(H, TOKEN_QUERY, tok) then
    Exit;
  try
    n := 0;
    GetTokenInformation(tok, TokenUser, nil, 0, n);
    if n = 0 then
      Exit;
    SetLength(buf, n);
    if GetTokenInformation(tok, TokenUser, @buf[0], n, n) then
      Result := TckEqualSid(PSIDAndAttributes(@buf[0])^.Sid, Mine);
  finally
    CloseHandle(tok);
  end;
end;

type
  TPInfo = record
    Pid: DWORD;
    Key, Exe: string;
    Mem: Int64;
    T0: Int64;          // thời gian CPU (100 ns) lần đo 1
    Own: Boolean;
    Cpu: Double;
  end;

function CpuTime(H: THandle): Int64;
var
  c, e, k, u: TFileTime;
begin
  Result := 0;
  if GetProcessTimes(H, c, e, k, u) then
    Result := Int64(k) + Int64(u);
end;

function ListRunning(SampleMs: Integer): TRunApps;
var
  snap, h: THandle;
  e: TProcEntry32W;
  ps: array of TPInfo;
  pi: TPInfo;
  mine: Pointer;
  sidBuf: TBytes;
  m: TProcMemEx;
  buf: array[0..1023] of WideChar;
  n: DWORD;
  i, k, cores: Integer;
  t0, el: QWord;
  map: TStringList;
begin
  Result := nil;
  ps := nil;
  mine := OwnSid(sidBuf);
  snap := TckSnapshot(TH32CS_SNAPPROCESS, 0);
  if snap = INVALID_HANDLE_VALUE then
    Exit;
  try
    FillChar(e, SizeOf(e), 0);
    e.dwSize := SizeOf(e);
    if TckProcFirst(snap, e) then
      repeat
        if e.th32ProcessID = 0 then
          Continue;
        pi := Default(TPInfo);
        pi.Pid := e.th32ProcessID;
        pi.Key := LowerCase(ChangeFileExt(UTF8Encode(UnicodeString(PWideChar(@e.szExeFile[0]))), ''));
        h := OpenProcess(PROC_QUERY_LIMITED, False, pi.Pid);
        if h <> 0 then
        begin
          n := Length(buf);
          if TckImageName(h, 0, @buf[0], n) then
            pi.Exe := UTF8Encode(UnicodeString(PWideChar(@buf[0])));
          FillChar(m, SizeOf(m), 0);
          m.cb := SizeOf(m);
          if TckProcMem(h, m, SizeOf(m)) then
            pi.Mem := Min(Int64(m.WorkingSetSize), Int64(m.PrivateUsage));
          pi.T0 := CpuTime(h);
          pi.Own := SameUser(h, mine);
          CloseHandle(h);
        end;
        SetLength(ps, Length(ps) + 1);
        ps[High(ps)] := pi;
      until not TckProcNext(snap, e);
  finally
    CloseHandle(snap);
  end;
  // lần đo 2: CPU
  t0 := GetTickCount64;
  Sleep(Max(200, SampleMs));
  el := Max(QWord(1), GetTickCount64 - t0);
  cores := Max(1, TThread.ProcessorCount);
  for i := 0 to High(ps) do
    if ps[i].T0 > 0 then
    begin
      h := OpenProcess(PROC_QUERY_LIMITED, False, ps[i].Pid);
      if h <> 0 then
      begin
        ps[i].Cpu := Max(0, CpuTime(h) - ps[i].T0) / 10000 / el / cores * 100;
        CloseHandle(h);
      end;
    end;
  // gộp theo tệp chạy
  map := TStringList.Create;
  try
    map.Sorted := True;
    for pi in ps do
    begin
      if (pi.Key = '') or (pi.Key = 'system idle process') then   {noi18n}
        Continue;
      k := map.IndexOf(pi.Key);
      if k < 0 then
      begin
        SetLength(Result, Length(Result) + 1);
        k := High(Result);
        Result[k] := Default(TRunApp);
        Result[k].Key := pi.Key;
        Result[k].Own := True;
        Result[k].Critical := IsCritical(pi.Key);
        map.AddObject(pi.Key, TObject(PtrInt(k)));
      end
      else
        k := PtrInt(map.Objects[k]);
      with Result[k] do
      begin
        SetLength(Pids, Length(Pids) + 1);
        Pids[High(Pids)] := pi.Pid;
        Inc(Mem, pi.Mem);
        Cpu := Cpu + pi.Cpu;
        if (Exe = '') and (pi.Exe <> '') then
          Exe := pi.Exe;
        if not pi.Own then
          Own := False;
      end;
    end;
  finally
    map.Free;
  end;
  for i := 0 to High(Result) do
  begin
    Result[i].Name := FileDescription(Result[i].Exe);
    if Result[i].Name = '' then
      Result[i].Name := ChangeFileExt(ExtractFileName(IfThen(Result[i].Exe <> '', Result[i].Exe, Result[i].Key)), '');
  end;
  SortRun(Result);
end;

function PidApp(Pid: Integer; out Key, Name, Exe: string; out Own: Boolean): Boolean;
var
  h: THandle;
  buf: array[0..1023] of WideChar;
  n: DWORD;
  sb: TBytes;
begin
  Key := '';
  Name := '';
  Exe := '';
  Own := False;
  Result := False;
  if Pid <= 0 then
    Exit;
  h := OpenProcess(PROC_QUERY_LIMITED, False, Pid);
  if h = 0 then
    Exit;
  try
    n := Length(buf);
    if TckImageName(h, 0, @buf[0], n) then
      Exe := UTF8Encode(UnicodeString(PWideChar(@buf[0])));
    Own := SameUser(h, OwnSid(sb));
  finally
    CloseHandle(h);
  end;
  Key := LowerCase(ChangeFileExt(ExtractFileName(Exe), ''));
  Name := FileDescription(Exe);
  if Name = '' then
    Name := ChangeFileExt(ExtractFileName(Exe), '');
  Result := Exe <> '';
end;

type
  TCloseCtx = record
    Pids: array of Integer;
  end;
  PCloseCtx = ^TCloseCtx;

function CloseWndProc(W: HWND; L: LPARAM): BOOL; stdcall;
var
  pid: DWORD;
  i: Integer;
  c: PCloseCtx;
begin
  Result := True;
  c := PCloseCtx(L);
  pid := 0;
  GetWindowThreadProcessId(W, @pid);
  for i := 0 to High(c^.Pids) do
    if DWORD(c^.Pids[i]) = pid then
    begin
      if IsWindowVisible(W) and (GetWindow(W, GW_OWNER) = 0) then
        PostMessageW(W, WM_CLOSE, 0, 0);
      Break;
    end;
end;

function Alive(Pid: Integer): Boolean;
var
  h: THandle;
  code: DWORD;
begin
  Result := False;
  h := OpenProcess(PROC_QUERY_LIMITED, False, Pid);
  if h = 0 then
    Exit;
  code := 0;
  Result := GetExitCodeProcess(h, code) and (code = STILL_ACTIVE);
  CloseHandle(h);
end;

function EndApp(const A: TRunApp; Force: Boolean; WaitMs: Integer; out StillRunning: Integer; out Err: string): Boolean;
var
  ctx: TCloseCtx;
  pid: Integer;
  h: THandle;
  t0: QWord;
begin
  Err := '';
  StillRunning := 0;
  if A.Critical or not A.Own then
  begin
    Err := _('Tiến trình hệ thống / của tài khoản khác – tCleanKit không kết thúc.');
    Exit(False);
  end;
  if Force then
  begin
    for pid in A.Pids do
    begin
      h := OpenProcess(PROCESS_TERMINATE or PROC_QUERY_LIMITED, False, pid);
      if h <> 0 then
      begin
        TerminateProcess(h, 1);
        CloseHandle(h);
      end;
    end;
  end
  else
  begin
    ctx.Pids := A.Pids;
    EnumWindows(@CloseWndProc, LPARAM(@ctx));
  end;
  t0 := GetTickCount64;
  repeat
    StillRunning := 0;
    for pid in A.Pids do
      if Alive(pid) then
        Inc(StillRunning);
    if StillRunning = 0 then
      Break;
    Sleep(250);
  until GetTickCount64 - t0 > QWord(Max(500, WaitMs));
  Result := StillRunning = 0;
end;

function RestartComputer(out Err: string): Boolean;
var
  o: string;
begin
  Err := '';
  // /t 0 không kèm /f: ứng dụng còn tài liệu chưa lưu vẫn được hỏi
  Result := RunCapture('shutdown.exe', ['/r', '/t', '0'], o, 15000) = 0;   {noi18n}
  if not Result then
    Err := Trim(o);
end;

function OpenTaskManager: Boolean;
begin
  Result := Launch('taskmgr.exe');   {noi18n}
end;

{ ====================================================================== Linux / macOS }
{$ELSE}

function ReadText(const F: string): string;
var
  l: TStringList;
begin
  Result := '';
  l := TStringList.Create;
  try
    try
      l.LoadFromFile(F);
      Result := l.Text;
    except
      Result := '';
    end;
  finally
    l.Free;
  end;
end;

function SysUptime: Int64;
{$IFDEF DARWIN}
var
  o: string;
  p: Integer;
begin
  Result := 0;
  // { sec = 1700000000, usec = 0 } Thu Nov ...
  if RunCapture('/usr/sbin/sysctl', ['-n', 'kern.boottime'], o, 5000) = 0 then   {noi18n}
  begin
    p := Pos('sec = ', o);   {noi18n}
    if p > 0 then
      Result := DateTimeToUnix(Now, False) - StrToInt64Def(ExtractWord(1, Copy(o, p + 6, 20), [',', ' ']), 0);
  end;
  if Result < 0 then
    Result := 0;
end;
{$ELSE}
var
  t: string;
begin
  t := ReadText('/proc/uptime');   {noi18n}
  Result := Trunc(StrToFloatDef(ExtractWord(1, t, [' ', #10]), 0, DefaultFormatSettings));
end;
{$ENDIF}

function RebootPending(out Why: string): Boolean;
begin
  Why := '';
  {$IFNDEF DARWIN}
  if FileExists('/var/run/reboot-required') then   {noi18n}
    Why := _('cập nhật hệ thống');
  {$ENDIF}
  Result := Why <> '';
end;

function MemInfo(out Total, Avail: Int64): Boolean;
{$IFDEF DARWIN}
var
  o, l: string;
  page, free: Int64;
begin
  Total := 0;
  Avail := 0;
  if RunCapture('/usr/sbin/sysctl', ['-n', 'hw.memsize'], o, 5000) = 0 then   {noi18n}
    Total := StrToInt64Def(Trim(o), 0);
  page := 4096;
  free := 0;
  if RunCapture('/usr/bin/vm_stat', [], o, 5000) = 0 then   {noi18n}
    for l in o.Split([#10]) do
    begin
      if Pos('page size of', l) > 0 then   {noi18n}
        page := StrToInt64Def(ExtractWord(8, l, [' ']), 4096)
      else if AnsiStartsStr('Pages free:', l) or AnsiStartsStr('Pages inactive:', l) or
        AnsiStartsStr('Pages speculative:', l) or AnsiStartsStr('Pages purgeable:', l) then   {noi18n}
        Inc(free, StrToInt64Def(Trim(ExtractWord(2, l, [':', '.'])), 0));
    end;
  Avail := free * page;
  Result := Total > 0;
end;
{$ELSE}
var
  l: string;
  function Kb(const S: string): Int64;
  begin
    Result := StrToInt64Def(ExtractWord(2, S, [' ', #9]), 0) * 1024;
  end;
begin
  Total := 0;
  Avail := 0;
  for l in ReadText('/proc/meminfo').Split([#10]) do   {noi18n}
    if AnsiStartsStr('MemTotal:', l) then   {noi18n}
      Total := Kb(l)
    else if AnsiStartsStr('MemAvailable:', l) then   {noi18n}
      Avail := Kb(l);
  Result := Total > 0;
end;
{$ENDIF}

type
  TPInfo = record
    Pid: Integer;
    Key, Exe, Name: string;
    Mem: Int64;
    T0: Int64;
    Own: Boolean;
    Cpu: Double;
  end;
  TPInfos = array of TPInfo;

{$IFDEF DARWIN}
function Collect(SampleMs: Integer): TPInfos;
var
  o, l, cmd: string;
  f: TStringArray;
  pi: TPInfo;
  me: Integer;
begin
  Result := nil;
  me := fpGetUid;
  if RunCapture('/bin/ps', ['-axo', 'pid=,uid=,rss=,%cpu=,comm='], o, 15000) <> 0 then   {noi18n}
    Exit;
  for l in o.Split([#10]) do
  begin
    f := Trim(l).Split([' '], TStringSplitOptions.ExcludeEmpty);
    if Length(f) < 5 then
      Continue;
    cmd := Copy(Trim(l), Pos(f[4], Trim(l)), MaxInt);
    pi := Default(TPInfo);
    pi.Pid := StrToIntDef(f[0], 0);
    pi.Own := StrToIntDef(f[1], -1) = me;
    pi.Mem := StrToInt64Def(f[2], 0) * 1024;
    pi.Cpu := StrToFloatDef(f[3], 0, DefaultFormatSettings) / Max(1, TThread.ProcessorCount);
    pi.Exe := cmd;
    // /Applications/Zalo.app/Contents/MacOS/Zalo → Zalo; tiến trình phụ "... Helper (Renderer)" gộp về app
    if Pos('.app/', cmd) > 0 then
      pi.Name := ChangeFileExt(ExtractFileName(Copy(cmd, 1, Pos('.app/', cmd) + 3)), '')   {noi18n}
    else
      pi.Name := ExtractFileName(cmd);
    pi.Key := LowerCase(pi.Name);
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := pi;
  end;
end;
{$ELSE}
function ProcCpu(Pid: Integer): Int64;
var
  t: string;
  f: TStringArray;
  p: Integer;
begin
  Result := -1;
  t := ReadText('/proc/' + IntToStr(Pid) + '/stat');   {noi18n}
  p := RPos(')', t);
  if p = 0 then
    Exit;
  f := Trim(Copy(t, p + 1, MaxInt)).Split([' ']);
  if Length(f) > 12 then
    Result := StrToInt64Def(f[11], 0) + StrToInt64Def(f[12], 0);
end;

function Collect(SampleMs: Integer): TPInfos;
var
  sr: TSearchRec;
  pid, me, i: Integer;
  pi: TPInfo;
  st, l, cmd: string;
  anon, shm: Int64;
  t0, el: QWord;
  hz: Double;
begin
  Result := nil;
  me := fpGetUid;
  if FindFirst('/proc/*', faDirectory, sr) = 0 then   {noi18n}
  begin
    repeat
      pid := StrToIntDef(sr.Name, 0);
      if pid <= 0 then
        Continue;
      cmd := ReadText('/proc/' + sr.Name + '/cmdline');   {noi18n}
      if cmd = '' then
        Continue;   // luồng nhân
      cmd := Copy(cmd, 1, Pos(#0, cmd + #0) - 1);
      st := ReadText('/proc/' + sr.Name + '/status');   {noi18n}
      pi := Default(TPInfo);
      pi.Pid := pid;
      anon := 0;
      shm := 0;
      for l in st.Split([#10]) do
        if AnsiStartsStr('Uid:', l) then   {noi18n}
          pi.Own := StrToIntDef(ExtractWord(2, l, [' ', #9]), -1) = me
        else if AnsiStartsStr('RssAnon:', l) then   {noi18n}
          anon := StrToInt64Def(ExtractWord(2, l, [' ', #9]), 0)
        else if AnsiStartsStr('RssShmem:', l) then   {noi18n}
          shm := StrToInt64Def(ExtractWord(2, l, [' ', #9]), 0)
        else if AnsiStartsStr('Name:', l) then   {noi18n}
          pi.Name := Trim(Copy(l, 6, MaxInt));
      pi.Mem := (anon + shm) * 1024;
      pi.Exe := cmd;
      if (cmd <> '') and (cmd[1] = '/') then
        pi.Name := ExtractFileName(cmd)
      else if Pos(' ', cmd) = 0 then
        pi.Name := ExtractFileName(cmd);
      pi.Key := LowerCase(pi.Name);
      pi.T0 := ProcCpu(pid);
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := pi;
    until FindNext(sr) <> 0;
    SysUtils.FindClose(sr);
  end;
  t0 := GetTickCount64;
  Sleep(Max(200, SampleMs));
  el := Max(QWord(1), GetTickCount64 - t0);
  hz := 100;   // USER_HZ
  for i := 0 to High(Result) do
    if Result[i].T0 >= 0 then
      Result[i].Cpu := Max(0, ProcCpu(Result[i].Pid) - Result[i].T0) / hz * 1000 / el / Max(1, TThread.ProcessorCount) * 100;
end;
{$ENDIF}

function ListRunning(SampleMs: Integer): TRunApps;
var
  ps: TPInfos;
  pi: TPInfo;
  map: TStringList;
  k: Integer;
begin
  Result := nil;
  ps := Collect(SampleMs);
  map := TStringList.Create;
  try
    map.Sorted := True;
    for pi in ps do
    begin
      if pi.Key = '' then
        Continue;
      k := map.IndexOf(pi.Key);
      if k < 0 then
      begin
        SetLength(Result, Length(Result) + 1);
        k := High(Result);
        Result[k] := Default(TRunApp);
        Result[k].Key := pi.Key;
        Result[k].Name := pi.Name;
        Result[k].Exe := pi.Exe;
        Result[k].Own := True;
        Result[k].Critical := IsCritical(pi.Key);
        map.AddObject(pi.Key, TObject(PtrInt(k)));
      end
      else
        k := PtrInt(map.Objects[k]);
      with Result[k] do
      begin
        SetLength(Pids, Length(Pids) + 1);
        Pids[High(Pids)] := pi.Pid;
        Inc(Mem, pi.Mem);
        Cpu := Cpu + pi.Cpu;
        if not pi.Own then
          Own := False;
      end;
    end;
  finally
    map.Free;
  end;
  SortRun(Result);
end;

function PidApp(Pid: Integer; out Key, Name, Exe: string; out Own: Boolean): Boolean;
var
  st, l: string;
begin
  Key := '';
  Name := '';
  Own := False;
  {$IFDEF DARWIN}
  Exe := '';
  if RunCapture('/bin/ps', ['-o', 'uid=,comm=', '-p', IntToStr(Pid)], st, 5000) = 0 then   {noi18n}
  begin
    st := Trim(st);
    Own := StrToIntDef(ExtractWord(1, st, [' ']), -1) = fpGetUid;
    Exe := Trim(Copy(st, Pos(' ', st + ' ') + 1, MaxInt));
  end;
  {$ELSE}
  Exe := ReadText('/proc/' + IntToStr(Pid) + '/cmdline');   {noi18n}
  Exe := Copy(Exe, 1, Pos(#0, Exe + #0) - 1);
  st := ReadText('/proc/' + IntToStr(Pid) + '/status');   {noi18n}
  for l in st.Split([#10]) do
    if AnsiStartsStr('Uid:', l) then   {noi18n}
      Own := StrToIntDef(ExtractWord(2, l, [' ', #9]), -1) = fpGetUid;
  {$ENDIF}
  Name := ExtractFileName(Exe);
  Key := LowerCase(Name);
  Result := Exe <> '';
end;

function EndApp(const A: TRunApp; Force: Boolean; WaitMs: Integer; out StillRunning: Integer; out Err: string): Boolean;
var
  pid: Integer;
  t0: QWord;
begin
  Err := '';
  StillRunning := 0;
  if A.Critical or not A.Own then
  begin
    Err := _('Tiến trình hệ thống / của tài khoản khác – tCleanKit không kết thúc.');
    Exit(False);
  end;
  for pid in A.Pids do
    if Force then
      fpKill(pid, SIGKILL)
    else
      fpKill(pid, SIGTERM);
  t0 := GetTickCount64;
  repeat
    StillRunning := 0;
    for pid in A.Pids do
      if fpKill(pid, 0) = 0 then
        Inc(StillRunning);
    if StillRunning = 0 then
      Break;
    Sleep(250);
  until GetTickCount64 - t0 > QWord(Max(500, WaitMs));
  Result := StillRunning = 0;
end;

function RestartComputer(out Err: string): Boolean;
var
  o: string;
begin
  Err := '';
  {$IFDEF DARWIN}
  // như menu Apple › Khởi động lại: ứng dụng được hỏi lưu
  Result := RunCapture('/usr/bin/osascript', ['-e', 'tell application "System Events" to restart'], o, 30000) = 0;   {noi18n}
  {$ELSE}
  Result := RunCapture('systemctl', ['reboot'], o, 30000) = 0;   {noi18n}
  {$ENDIF}
  if not Result then
    Err := Trim(o);
end;

function OpenTaskManager: Boolean;
{$IFDEF DARWIN}
var
  o: string;
begin
  Result := RunCapture('/usr/bin/open', ['-a', 'Activity Monitor'], o, 10000) = 0;   {noi18n}
end;
{$ELSE}
const
  MONS: array[0..5] of string = ('gnome-system-monitor', 'plasma-systemmonitor', 'ksysguard', 'xfce4-taskmanager',
    'mate-system-monitor', 'lxtask');   {noi18n}
var
  m, p: string;
begin
  Result := False;
  for m in MONS do
  begin
    p := ExeSearch(m, GetEnvironmentVariable('PATH'));   {noi18n}
    if p <> '' then
      Exit(Launch(p));
  end;
end;
{$ENDIF}
{$ENDIF}

{ ====================================================================== lời khuyên }

function KeyIn(const Key: string; const L: array of string): Boolean;
var
  x: string;
begin
  for x in L do
    if Key = x then
      Exit(True);
  Result := False;
end;

procedure AdviseRunning(var A: TRunApps);
var
  i: Integer;
  k, t: string;
begin
  for i := 0 to High(A) do
  begin
    k := A[i].Key;
    t := '';
    if KeyIn(k, ['msedge', 'microsoft edge']) then   {noi18n}
      t := _('Edge vẫn chạy nền khi đã đóng: tắt Tăng tốc khởi động và "Tiếp tục chạy tiện ích nền" ở Cài đặt › Hệ thống và hiệu suất; bật Thẻ ngủ / Chế độ hiệu quả.')
    else if KeyIn(k, ['chrome', 'google chrome', 'brave', 'opera', 'vivaldi', 'coccoc', 'browser']) then   {noi18n}
      t := _('Trình duyệt: mỗi thẻ / tiện ích là một tiến trình. Bật Tiết kiệm bộ nhớ (Cài đặt › Hiệu suất), đóng bớt thẻ, gỡ tiện ích không dùng.')
    else if KeyIn(k, ['firefox', 'firefox-esr']) then   {noi18n}
      t := _('Firefox: đóng bớt thẻ, gỡ tiện ích không dùng; about:processes cho biết thẻ nào tốn nhiều.')
    else if KeyIn(k, ['zalo', 'telegram', 'discord', 'slack', 'skype', 'whatsapp', 'messenger', 'viber', 'signal']) then   {noi18n}
      t := _('Ứng dụng liên lạc vẫn chạy ngầm khi đóng cửa sổ – thoát hẳn ở biểu tượng khay khi không dùng.')
    else if KeyIn(k, ['teams', 'ms-teams', 'zoom']) then   {noi18n}
      t := _('Thoát hẳn khi không họp; tắt tự khởi động trong cài đặt của ứng dụng.')
    else if KeyIn(k, ['onedrive', 'dropbox', 'googledrivefs', 'google drive']) then   {noi18n}
      t := _('Đồng bộ đám mây: tạm dừng đồng bộ thay vì kết thúc, kẻo tệp đang đồng bộ dở.')
    else if KeyIn(k, ['steam', 'steamwebhelper', 'epicgameslauncher', 'battle.net', 'eadesktop']) then   {noi18n}
      t := _('Trình chạy game chạy ngầm – thoát khi không chơi; tắt khởi động cùng máy trong cài đặt của nó.')
    else if KeyIn(k, ['ollama', 'ollama app', 'lm studio', 'lmstudio']) then   {noi18n}
      t := _('Model AI đang nạp chiếm RAM – ollama stop <model> hoặc đẩy model ra (eject) trong LM Studio.')
    else if KeyIn(k, ['vmmem', 'vmmemwsl', 'docker desktop', 'com.docker.backend']) then   {noi18n}
      t := _('Máy ảo WSL / Docker: wsl --shutdown hoặc thoát Docker Desktop; giới hạn RAM bằng .wslconfig.')
    else if KeyIn(k, ['code', 'cursor', 'windsurf', 'devenv', 'idea64', 'studio64']) then   {noi18n}
      t := _('Trình soạn mã: tắt bớt tiện ích mở rộng, đóng dự án không dùng.')
    else if KeyIn(k, ['msmpeng', 'mpdefendercoreservice', 'nissrv']) then   {noi18n}
      t := _('Bảo vệ chống virus của Windows – nên giữ.')
    else if A[i].Critical then
      t := _('Thành phần hệ thống – không kết thúc.');
    if A[i].Startup then
      t := Trim(t + ' ' + _('Tự chạy khi bật máy – tắt ở trang Khởi động cùng máy nếu không cần ngay.'));
    if (t = '') and (A[i].Mem >= Int64(1024) * 1024 * 1024) then
      t := _('Dùng nhiều bộ nhớ – đóng nếu không dùng; luôn cao thì xem bản cập nhật của ứng dụng.');
    if (t = '') and (A[i].Cpu >= 25) then
      t := _('Đang dùng nhiều CPU – chờ xong việc, hoặc đóng nếu không dùng.');
    A[i].Tip := t;
  end;
end;

finalization
  {$IFDEF WINDOWS}
  GDesc.Free;
  {$ENDIF}
end.
