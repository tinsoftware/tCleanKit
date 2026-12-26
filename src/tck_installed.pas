unit tck_installed;

{ Phần mềm › Đã cài đặt: danh sách phần mềm, dung lượng cài đặt, gỡ bằng trình gỡ chính thức, tìm tệp còn sót sau khi gỡ.
  - Windows: đọc (chỉ đọc) khoá Uninstall trong registry – HKLM 64 / 32 bit, HKCU; bỏ thành phần hệ thống, bản cập nhật.
    Gỡ = chạy đúng UninstallString nhà phát triển khai báo (MSI: msiexec /X{mã}), Windows tự hỏi quyền quản trị.
  - Linux: dpkg / rpm, Flatpak, Snap (gỡ: hiện lệnh để người dùng tự chạy). macOS: /Applications (gỡ: kéo vào Thùng rác).
  - Tệp còn sót: thư mục trùng tên ứng dụng / nhà phát hành trong Program Files, AppData, ProgramData, Start Menu… –
    chỉ xét SAU KHI đã gỡ, bỏ thư mục trùng tên phần mềm khác còn cài. Dọn qua tck_clean (cách ly, hoàn tác được).
    Khoá registry còn sót: CHỈ BÁO – tCleanKit không xoá registry (cam kết an toàn).
  Không phụ thuộc LCL. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tck_scan, tck_appsize;

type
  TInstalledApp = record
    Key: string;               // Windows: "HKLM64|<tên khoá>" · Linux: "deb|<gói>" "flatpak|<id>" "snap|<tên>" · mac: "app|<đường dẫn .app>"
    Name, Publisher, Version, InstallDate, Location, Uninstall, Source: string;
    Bytes: Int64;              // -1 = chưa rõ
    IsApp: Boolean;            // ứng dụng có giao diện (Linux: gói có tệp .desktop) – không phải thư viện / gói hệ thống
    SizeKnown: Boolean;        // theo khai báo của trình cài đặt (EstimatedSize / Installed-Size) hoặc đã đo
  end;
  TInstalledApps = array of TInstalledApp;

  TLeftKind = (lkDir, lkFile, lkRegistry);
  TLeftover = record
    Kind: TLeftKind;
    Path: string;
    Bytes: Int64;
    Files: Integer;
    Why: string;               // lý do khớp (đã dịch)
  end;
  TLeftovers = array of TLeftover;

{ danh sách phần mềm đã cài (xếp theo tên); MeasureMissing: đo thư mục cài đặt khi trình cài không khai báo dung lượng }
function ListInstalled(MeasureMissing: Boolean; Cancel: PBoolean): TInstalledApps;
{ còn cài không (theo Key) }
function StillInstalled(const App: TInstalledApp): Boolean;
{ có thể chạy trình gỡ từ tCleanKit không (Windows: có UninstallString) }
function CanUninstall(const App: TInstalledApp): Boolean;
{ lệnh gỡ để người dùng tự chạy (Linux / macOS) – '' nếu không có }
function UninstallHint(const App: TInstalledApp): string;
{ chạy trình gỡ chính thức và chờ xong (Windows). Cancel: thôi chờ. Trả False + Err nếu không chạy được. }
function RunUninstaller(const App: TInstalledApp; Cancel: PBoolean; out Err: string): Boolean;
{ tìm tệp / thư mục / khoá registry còn sót của App (đã gỡ); Others = danh sách còn cài để tránh nhầm }
function FindLeftovers(const App: TInstalledApp; const Others: TInstalledApps): TLeftovers;
{ tạo kết quả dọn (quy tắc nội bộ tck.leftovers, mức Cân nhắc → cách ly) từ các mục đã chọn }
function LeftoversToResult(const L: TLeftovers; const Sel: array of Boolean): TRuleResult;
{ Dữ liệu ứng dụng › Dung lượng ứng dụng: đánh dấu Orphan cho thư mục TỰ PHÁT HIỆN (Def < 0) không khớp tên / nhà phát hành /
  thư mục cài đặt của phần mềm nào còn cài và không có tệp nào sửa trong MinDays ngày. Chỉ Windows (danh sách Uninstall đủ tin
  cậy); bỏ gói Store, tên quá ngắn, thư mục chung của hệ thống / trình điều khiển / công cụ dòng lệnh. Trả số mục đánh dấu. }
function MarkOrphans(var U: TAppUses; MinDays: Integer): Integer;
{ thư mục của mục Orphan → quy tắc nội bộ tck.leftovers (mức 1) để dọn vào cách ly qua tck_clean }
function OrphanToResult(const A: TAppUse): TRuleResult;

const
  ORPHAN_DAYS = 60;

{ tên chuẩn hoá để so khớp: chữ thường, bỏ ký tự đặc biệt, bỏ số phiên bản / x64 / (64-bit) }
function NormAppName(const N: string): string;

implementation

uses
  {$IFDEF WINDOWS}Windows, ShellApi, Registry,{$ENDIF}
  StrUtils, Math, DateUtils, tck_sys, tck_i18n, tck_rules, tck_relocate, tck_model;

function NormAppName(const N: string): string;
var
  w, x: string;
  parts: TStringArray;
  c: Char;
  digitsOnly: Boolean;
begin
  Result := '';
  parts := LowerCase(N).Replace('(', ' ').Replace(')', ' ').Replace('-', ' ').Replace('_', ' ').Split([' ', #9]);
  for w in parts do
  begin
    if (w = '') or (w = 'x64') or (w = 'x86') or (w = '64') or (w = '32') or (w = 'bit') or (w = '64bit') or
      (w = '32bit') or (w = 'version') or (w = 'v') then
      Continue;
    digitsOnly := True;
    for c in w do
      if not (c in ['0'..'9', '.', ',', 'v']) then
        digitsOnly := False;
    if digitsOnly then
      Continue;   // số phiên bản: 1.2.3, v2
    x := '';
    for c in w do
      if (c in ['a'..'z', '0'..'9']) or (Ord(c) >= 128) then
        x := x + c;
    Result := Result + x;
  end;
end;

{ ---------- liệt kê ---------- }

procedure SortApps(var A: TInstalledApps);
var
  i, j: Integer;
  t: TInstalledApp;
begin
  for i := 1 to High(A) do
  begin
    t := A[i];
    j := i - 1;
    while (j >= 0) and (CompareText(A[j].Name, t.Name) > 0) do
    begin
      A[j + 1] := A[j];
      Dec(j);
    end;
    A[j + 1] := t;
  end;
end;

procedure MeasureDir(const D: string; out B: Int64);
var
  f: Integer;
begin
  DirStats(D, B, f);
end;

{$IFDEF WINDOWS}
const
  UNINST = 'SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall';

// Đọc giá trị registry dạng chuỗi bất kể kiểu khai báo (một số trình cài ghi InstallDate / Publisher là DWORD,
// nhị phân…) – ReadString báo lỗi "Invalid registry data type" làm hỏng cả danh sách.
function RegText(r: TRegistry; const N: string): string;
var
  v: Int64;
begin
  Result := '';
  try
    if not r.ValueExists(N) then
      Exit;
    case r.GetDataType(N) of
      rdString, rdExpandString:
        Result := r.ReadString(N);
      rdInteger:
      begin
        v := LongWord(r.ReadInteger(N));
        // InstallDate DWORD: yyyymmdd hoặc giây Unix
        if (v > 315532800) and (v < 4102444800) and (N = 'InstallDate') then   {noi18n}
          Result := FormatDateTime('yyyymmdd', UnixToDateTime(v))   {noi18n}
        else
          Result := IntToStr(v);
      end;
    end;
  except
    Result := '';
  end;
end;

procedure ReadHive(Root: HKEY; Access: LongWord; const Tag: string; var L: TInstalledApps; Seen: TStringList);
var
  r: TRegistry;
  keys: TStringList;
  k, nm, dedup: string;
  a: TInstalledApp;
begin
  r := TRegistry.Create(KEY_READ or Access);
  keys := TStringList.Create;
  try
    r.RootKey := Root;
    if not r.OpenKeyReadOnly(UNINST) then
      Exit;
    r.GetKeyNames(keys);
    r.CloseKey;
    for k in keys do
    begin
      if not r.OpenKeyReadOnly(UNINST + '\' + k) then
        Continue;
      try
        if not r.ValueExists('DisplayName') then
          Continue;
        nm := Trim(RegText(r, 'DisplayName'));
        if nm = '' then
          Continue;
        // thành phần hệ thống, bản cập nhật, gói con – Windows ẩn khỏi Ứng dụng đã cài
        if r.ValueExists('SystemComponent') and (r.GetDataType('SystemComponent') = rdInteger) and
          (r.ReadInteger('SystemComponent') = 1) then
          Continue;
        if r.ValueExists('ParentKeyName') or r.ValueExists('ParentDisplayName') then
          Continue;
        if r.ValueExists('ReleaseType') and AnsiMatchText(RegText(r, 'ReleaseType'), ['Update', 'Hotfix', 'Security Update']) then
          Continue;
        if not (r.ValueExists('UninstallString') or r.ValueExists('QuietUninstallString')) then
          Continue;
        a := Default(TInstalledApp);
        a.Key := Tag + '|' + k;
        a.Name := nm;
        a.Source := 'registry';   {noi18n}
        a.IsApp := True;
        if r.ValueExists('Publisher') then
          a.Publisher := Trim(RegText(r, 'Publisher'));
        if r.ValueExists('DisplayVersion') then
          a.Version := Trim(RegText(r, 'DisplayVersion'));
        if r.ValueExists('InstallDate') then
          a.InstallDate := Trim(RegText(r, 'InstallDate'));
        if r.ValueExists('InstallLocation') then
          a.Location := ExcludeTrailingPathDelimiter(Trim(RegText(r, 'InstallLocation').Replace('"', '')));
        if r.ValueExists('UninstallString') then
          a.Uninstall := Trim(RegText(r, 'UninstallString'))
        else
          a.Uninstall := Trim(RegText(r, 'QuietUninstallString'));
        a.Bytes := -1;
        if r.ValueExists('EstimatedSize') and (r.GetDataType('EstimatedSize') = rdInteger) then
        begin
          a.Bytes := Int64(LongWord(r.ReadInteger('EstimatedSize'))) * 1024;
          a.SizeKnown := a.Bytes > 0;
        end;
        // cùng phần mềm khai ở cả HKLM 64 & 32 bit – giữ một
        dedup := LowerCase(nm + '|' + a.Version);
        if Seen.IndexOf(dedup) >= 0 then
          Continue;
        Seen.Add(dedup);
        SetLength(L, Length(L) + 1);
        L[High(L)] := a;
      finally
        r.CloseKey;
      end;
    end;
  finally
    keys.Free;
    r.Free;
  end;
end;

function HiveOf(const Tag: string; out Root: HKEY; out Access: LongWord): Boolean;
begin
  Result := True;
  Access := 0;
  if Tag = 'HKLM64' then
  begin
    Root := HKEY_LOCAL_MACHINE;
    Access := KEY_WOW64_64KEY;
  end
  else if Tag = 'HKLM32' then
  begin
    Root := HKEY_LOCAL_MACHINE;
    Access := KEY_WOW64_32KEY;
  end
  else if Tag = 'HKCU' then
    Root := HKEY_CURRENT_USER
  else
    Result := False;
end;
{$ENDIF}

{$IFDEF UNIX}
{ gói sở hữu tệp .desktop (ứng dụng có biểu tượng trong menu) }
function DesktopOwners(Rpm: Boolean): TStringList;
var
  outp, ln, x: string;
  sr: TSearchRec;
  files: array of string;
  sl: TStringList;
  p: Integer;
begin
  Result := TStringList.Create;
  Result.Sorted := True;
  Result.Duplicates := dupIgnore;
  if Rpm then
    files := ['-qf', '--queryformat', '%{NAME}\n']   {noi18n}
  else
    files := ['-S'];
  if FindFirst('/usr/share/applications/*.desktop', faAnyFile, sr) = 0 then
  begin
    repeat
      SetLength(files, Length(files) + 1);
      files[High(files)] := '/usr/share/applications/' + sr.Name;
    until FindNext(sr) <> 0;
    SysUtils.FindClose(sr);
  end;
  if Length(files) = IfThen(Rpm, 3, 1) then
    Exit;   // không có tệp .desktop nào
  sl := TStringList.Create;
  try
    if Rpm then
    begin
      RunCapture('rpm', files, outp);   {noi18n}
      sl.Text := outp;
      for ln in sl do
        if (ln <> '') and (Pos(' ', ln) = 0) then
          Result.Add(ln);
    end
    else
    begin
      RunCapture('dpkg-query', files, outp);   {noi18n}
      sl.Text := outp;
      for ln in sl do
      begin
        p := Pos(': ', ln);
        if p = 0 then
          Continue;
        for x in Copy(ln, 1, p - 1).Split([',']) do
          Result.Add(Trim(Copy(x, 1, Pos(':', x + ':') - 1)));   // bỏ :amd64
      end;
    end;
  finally
    sl.Free;
  end;
end;

procedure ListLinux(var L: TInstalledApps);
var
  outp, ln: string;
  f: TStringArray;
  a: TInstalledApp;
  sl, own: TStringList;
begin
  sl := TStringList.Create;
  own := nil;
  try
    if (FindTool('dpkg-query') <> '') and (RunCapture(FindTool('dpkg-query'),
      ['-W', '-f=${Package}\t${Version}\t${Installed-Size}\t${db:Status-Abbrev}\t${Maintainer}\n'], outp) = 0) then   {noi18n}
    begin
      own := DesktopOwners(False);
      sl.Text := outp;
      for ln in sl do
      begin
        f := ln.Split([#9]);
        if (Length(f) < 5) or not AnsiStartsStr('ii', f[3]) then
          Continue;
        a := Default(TInstalledApp);
        a.Key := 'deb|' + f[0];   {noi18n}
        a.Name := f[0];
        a.Version := f[1];
        a.Bytes := Int64(StrToIntDef(f[2], 0)) * 1024;
        a.SizeKnown := a.Bytes > 0;
        a.Publisher := Trim(Copy(f[4], 1, Pos('<', f[4] + '<') - 1));
        a.Source := 'apt';   {noi18n}
        a.IsApp := own.IndexOf(f[0]) >= 0;
        SetLength(L, Length(L) + 1);
        L[High(L)] := a;
      end;
    end
    else if (FindTool('rpm') <> '') and (RunCapture(FindTool('rpm'),
      ['-qa', '--queryformat', '%{NAME}\t%{VERSION}-%{RELEASE}\t%{SIZE}\t%{VENDOR}\n'], outp) = 0) then   {noi18n}
    begin
      own := DesktopOwners(True);
      sl.Text := outp;
      for ln in sl do
      begin
        f := ln.Split([#9]);
        if Length(f) < 4 then
          Continue;
        a := Default(TInstalledApp);
        a.Key := 'rpm|' + f[0];   {noi18n}
        a.Name := f[0];
        a.Version := f[1];
        a.Bytes := StrToInt64Def(f[2], 0);
        a.SizeKnown := a.Bytes > 0;
        a.Publisher := IfThen(f[3] = '(none)', '', f[3]);
        a.Source := 'rpm';   {noi18n}
        a.IsApp := own.IndexOf(f[0]) >= 0;
        SetLength(L, Length(L) + 1);
        L[High(L)] := a;
      end;
    end;
    if (FindTool('flatpak') <> '') and (RunCapture(FindTool('flatpak'),
      ['list', '--app', '--columns=application,name,version,size,installation'], outp) = 0) then   {noi18n}
    begin
      sl.Text := outp;
      for ln in sl do
      begin
        f := ln.Split([#9]);
        if Length(f) < 4 then
          Continue;
        a := Default(TInstalledApp);
        a.Key := 'flatpak|' + f[0] + IfThen((Length(f) > 4) and (Trim(f[4]) = 'user'), '|user', '');   {noi18n}
        a.Name := f[1];
        a.Version := f[2];
        a.Bytes := -1;
        a.Publisher := f[0];
        a.Source := 'flatpak';   {noi18n}
        a.IsApp := True;
        SetLength(L, Length(L) + 1);
        L[High(L)] := a;
      end;
    end;
    if (FindTool('snap') <> '') and (RunCapture(FindTool('snap'), ['list'], outp) = 0) then
    begin
      sl.Text := outp;
      for ln in sl do
      begin
        f := ln.Split([' '], TStringSplitOptions.ExcludeEmpty);
        if (Length(f) < 3) or (f[0] = 'Name') then
          Continue;
        a := Default(TInstalledApp);
        a.Key := 'snap|' + f[0];   {noi18n}
        a.Name := f[0];
        a.Version := f[1];
        a.Bytes := -1;
        a.Location := '/snap/' + f[0];
        a.Source := 'snap';   {noi18n}
        a.IsApp := True;
        if Length(f) > 4 then
          a.Publisher := f[4];
        SetLength(L, Length(L) + 1);
        L[High(L)] := a;
      end;
    end;
  finally
    sl.Free;
    own.Free;
  end;
end;
{$ENDIF}

{$IFDEF DARWIN}
procedure ListMac(var L: TInstalledApps);
  procedure Dir(const Base: string);
  var
    sr: TSearchRec;
    a: TInstalledApp;
  begin
    if FindFirst(Base + '*.app', faDirectory, sr) = 0 then
    begin
      repeat
        a := Default(TInstalledApp);
        a.Key := 'app|' + Base + sr.Name;   {noi18n}
        a.Name := ChangeFileExt(sr.Name, '');
        a.Location := Base + sr.Name;
        a.Bytes := -1;
        a.Source := 'Applications';   {noi18n}
        a.IsApp := True;
        SetLength(L, Length(L) + 1);
        L[High(L)] := a;
      until FindNext(sr) <> 0;
      SysUtils.FindClose(sr);
    end;
  end;
begin
  Dir('/Applications/');
  Dir(HomeDir + '/Applications/');
end;
{$ENDIF}

function ListInstalled(MeasureMissing: Boolean; Cancel: PBoolean): TInstalledApps;
var
  i: Integer;
  {$IFDEF WINDOWS}
  seen: TStringList;
  {$ENDIF}
begin
  Result := nil;
  {$IFDEF WINDOWS}
  seen := TStringList.Create;
  try
    seen.Sorted := True;
    ReadHive(HKEY_LOCAL_MACHINE, KEY_WOW64_64KEY, 'HKLM64', Result, seen);   {noi18n}
    ReadHive(HKEY_LOCAL_MACHINE, KEY_WOW64_32KEY, 'HKLM32', Result, seen);   {noi18n}
    ReadHive(HKEY_CURRENT_USER, 0, 'HKCU', Result, seen);   {noi18n}
  finally
    seen.Free;
  end;
  {$ELSE}
  {$IFDEF DARWIN}
  ListMac(Result);
  {$ELSE}
  ListLinux(Result);
  {$ENDIF}
  {$ENDIF}
  if MeasureMissing then
    for i := 0 to High(Result) do
    begin
      if (Cancel <> nil) and Cancel^ then
        Break;
      if (Result[i].Bytes < 0) and (Result[i].Location <> '') and DirectoryExists(Result[i].Location) then
      begin
        MeasureDir(Result[i].Location, Result[i].Bytes);
        Result[i].SizeKnown := True;
      end;
    end;
  SortApps(Result);
end;

function StillInstalled(const App: TInstalledApp): Boolean;
var
  tag, k: string;
  {$IFDEF WINDOWS}
  root: HKEY;
  acc: LongWord;
  r: TRegistry;
  {$ENDIF}
  outp: string;
begin
  tag := Copy(App.Key, 1, Pos('|', App.Key) - 1);
  k := Copy(App.Key, Pos('|', App.Key) + 1, MaxInt);
  Result := True;
  {$IFDEF WINDOWS}
  if HiveOf(tag, root, acc) then
  begin
    r := TRegistry.Create(KEY_READ or acc);
    try
      r.RootKey := root;
      Result := r.KeyExists(UNINST + '\' + k);
    finally
      r.Free;
    end;
  end;
  {$ELSE}
  if tag = 'deb' then
    Result := (RunCapture('dpkg-query', ['-W', '-f=${db:Status-Abbrev}', k], outp) = 0) and AnsiStartsStr('ii', outp)   {noi18n}
  else if tag = 'rpm' then
    Result := RunCapture('rpm', ['-q', k], outp) = 0
  else if tag = 'flatpak' then
    Result := RunCapture('flatpak', ['info', Copy(k, 1, Pos('|', k + '|') - 1)], outp) = 0
  else if tag = 'snap' then
    Result := DirectoryExists('/snap/' + k)
  else if tag = 'app' then
    Result := DirectoryExists(k);
  {$ENDIF}
end;

function CanUninstall(const App: TInstalledApp): Boolean;
begin
  {$IFDEF WINDOWS}
  Result := App.Uninstall <> '';
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

function UninstallHint(const App: TInstalledApp): string;
var
  tag, k: string;
begin
  tag := Copy(App.Key, 1, Pos('|', App.Key) - 1);
  k := Copy(App.Key, Pos('|', App.Key) + 1, MaxInt);
  if tag = 'deb' then
    Result := 'sudo apt remove ' + k   {noi18n}
  else if tag = 'rpm' then
    Result := 'sudo dnf remove ' + k   {noi18n}
  else if tag = 'flatpak' then
    Result := 'flatpak uninstall ' + IfThen(AnsiEndsStr('|user', k), '--user ', '') + Copy(k, 1, Pos('|', k + '|') - 1)   {noi18n}
  else if tag = 'snap' then
    Result := 'sudo snap remove ' + k   {noi18n}
  else if tag = 'app' then
    Result := _('Finder › Ứng dụng: kéo ứng dụng vào Thùng rác (hoặc dùng trình gỡ đi kèm nếu nhà phát triển có).')
  else
    Result := '';
end;

{ ---------- gỡ (Windows) ---------- }

{$IFDEF WINDOWS}
procedure SplitCmd(const Cmd: string; out Exe, Params: string);
var
  c: string;
  p: Integer;
begin
  c := Trim(Cmd);
  if (c <> '') and (c[1] = '"') then
  begin
    p := PosEx('"', c, 2);
    if p = 0 then
      p := Length(c) + 1;
    Exe := Copy(c, 2, p - 2);
    Params := Trim(Copy(c, p + 1, MaxInt));
    Exit;
  end;
  p := Pos('.exe', LowerCase(c));
  if p > 0 then
  begin
    Exe := Copy(c, 1, p + 3);
    Params := Trim(Copy(c, p + 4, MaxInt));
  end
  else
  begin
    p := Pos(' ', c);
    if p = 0 then
      p := Length(c) + 1;
    Exe := Copy(c, 1, p - 1);
    Params := Trim(Copy(c, p + 1, MaxInt));
  end;
end;

function RunUninstaller(const App: TInstalledApp; Cancel: PBoolean; out Err: string): Boolean;
var
  exe, prm: string;
  wexe, wprm: UnicodeString;
  sei: TShellExecuteInfoW;
  t0: QWord;
begin
  Err := '';
  Result := False;
  if App.Uninstall = '' then
  begin
    Err := _('Phần mềm này không khai báo trình gỡ.');
    Exit;
  end;
  SplitCmd(App.Uninstall, exe, prm);
  // MSI: /I{mã} (sửa / cài) → /X{mã} (gỡ)
  if SameText(ExtractFileName(exe), 'msiexec.exe') or SameText(exe, 'msiexec') then
    prm := StringReplace(StringReplace(prm, '/I{', '/X{', [rfIgnoreCase]), '/i {', '/X {', [rfIgnoreCase]);
  wexe := UnicodeString(exe);
  wprm := UnicodeString(prm);
  FillChar(sei, SizeOf(sei), 0);
  sei.cbSize := SizeOf(sei);
  sei.fMask := SEE_MASK_NOCLOSEPROCESS or SEE_MASK_FLAG_NO_UI;
  sei.lpVerb := 'open';
  sei.lpFile := PWideChar(wexe);
  sei.lpParameters := PWideChar(wprm);
  sei.nShow := SW_SHOWNORMAL;
  if not ShellExecuteExW(@sei) then
  begin
    if GetLastError = ERROR_CANCELLED then
      Err := _('Bạn đã huỷ yêu cầu quyền quản trị.')
    else
      Err := Format(_('Không chạy được trình gỡ (%s).'), [SysErrorMessage(GetLastError)]);
    Exit;
  end;
  AuditLog('uninstall', App.Name + ' · ' + App.Uninstall);   {noi18n}
  if sei.hProcess <> 0 then
  begin
    while WaitForSingleObject(sei.hProcess, 500) = WAIT_TIMEOUT do
      if (Cancel <> nil) and Cancel^ then
        Break;
    CloseHandle(sei.hProcess);
  end;
  // nhiều trình gỡ (NSIS, Inno) tự chép ra thư mục tạm rồi thoát ngay – chờ khoá Uninstall biến mất
  t0 := GetTickCount64;
  while StillInstalled(App) and (GetTickCount64 - t0 < 30 * 60 * 1000) do
  begin
    if (Cancel <> nil) and Cancel^ then
      Break;
    Sleep(1000);
  end;
  Result := True;
end;
{$ELSE}
function RunUninstaller(const App: TInstalledApp; Cancel: PBoolean; out Err: string): Boolean;
begin
  Err := UninstallHint(App);
  Result := False;
end;
{$ENDIF}

{ ---------- tệp còn sót ---------- }

function LeftBases: TStringArray;
  procedure B(const P: string);
  var
    e: TStringArray;
    x: string;
  begin
    e := ExpandRulePath(P);
    for x in e do
      if DirectoryExists(x) then
      begin
        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := ExcludeTrailingPathDelimiter(x);
      end;
  end;
begin
  Result := nil;
  {$IFDEF WINDOWS}
  B('%PROGRAMFILES%');
  B('%PROGRAMFILES(X86)%');
  B('%PROGRAMDATA%');
  B('%APPDATA%');
  B('%LOCALAPPDATA%');
  B('%LOCALAPPDATA%\Programs');
  B('%USERPROFILE%\AppData\LocalLow');
  B('%APPDATA%\Microsoft\Windows\Start Menu\Programs');
  B('%PROGRAMDATA%\Microsoft\Windows\Start Menu\Programs');
  {$ELSE}
  {$IFDEF DARWIN}
  B('~/Library/Application Support');
  B('~/Library/Caches');
  B('~/Library/Preferences');
  B('~/Library/Containers');
  B('~/Library/Saved Application State');
  B('~/Library/Logs');
  {$ELSE}
  B('~/.config');
  B('~/.local/share');
  B('~/.cache');
  B('~/.var/app');
  B('~/snap');
  {$ENDIF}
  {$ENDIF}
end;

function FindLeftovers(const App: TInstalledApp; const Others: TInstalledApps): TLeftovers;
var
  nName, nPub, n, d, sub: string;
  bases: TStringArray;
  names: TStringList;
  sr, sr2: TSearchRec;
  o: TInstalledApp;
  base: string;

  function Taken(const Dir, NormNm: string): Boolean;
  var
    x: TInstalledApp;
  begin
    // thư mục trùng tên một phần mềm khác còn cài, hoặc chứa / nằm trong thư mục cài đặt của phần mềm khác
    if names.IndexOf(NormNm) >= 0 then
      Exit(True);
    for x in Others do
      if (x.Location <> '') and (x.Key <> App.Key) then
        if AnsiStartsText(IncludeTrailingPathDelimiter(Dir), IncludeTrailingPathDelimiter(x.Location)) or
          AnsiStartsText(IncludeTrailingPathDelimiter(x.Location), IncludeTrailingPathDelimiter(Dir)) then
          Exit(True);
    Result := False;
  end;

  procedure AddDir(const P, Why: string);
  var
    l: TLeftover;
    q: TLeftover;
  begin
    for q in Result do
      if SameText(q.Path, P) or AnsiStartsText(IncludeTrailingPathDelimiter(q.Path), P) then
        Exit;
    l := Default(TLeftover);
    l.Kind := lkDir;
    l.Path := P;
    l.Why := Why;
    DirStats(P, l.Bytes, l.Files);
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := l;
  end;

  procedure AddFile(const P, Why: string);
  var
    l: TLeftover;
  begin
    l := Default(TLeftover);
    l.Kind := lkFile;
    l.Path := P;
    l.Why := Why;
    l.Bytes := FileSizeOf(P);
    l.Files := 1;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := l;
  end;

  {$IFDEF WINDOWS}
  procedure RegCheck(Root: HKEY; const RootName, Path: string; Acc: LongWord);
  var
    r: TRegistry;
    l: TLeftover;
  begin
    r := TRegistry.Create(KEY_READ or Acc);
    try
      r.RootKey := Root;
      if r.KeyExists(Path) then
      begin
        l := Default(TLeftover);
        l.Kind := lkRegistry;
        l.Path := RootName + '\' + Path;
        l.Bytes := 0;
        l.Why := _('Khoá registry – chỉ báo, tCleanKit không xoá registry');
        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := l;
      end;
    finally
      r.Free;
    end;
  end;
  {$ENDIF}

begin
  Result := nil;
  nName := NormAppName(App.Name);
  nPub := NormAppName(App.Publisher);
  if Length(nName) < 3 then
    Exit;   // tên quá ngắn – dễ khớp nhầm
  names := TStringList.Create;
  try
    names.Sorted := True;
    names.Duplicates := dupIgnore;
    for o in Others do
      if o.Key <> App.Key then
        names.Add(NormAppName(o.Name));
    // 1. thư mục cài đặt khai báo còn lại
    //    (InstallLocation khai sai thành "C:\Program Files", thư mục người dùng, Màn hình nền… → không bao giờ đưa vào danh sách)
    if (App.Location <> '') and DirectoryExists(App.Location) and not ProtectedPath(App.Location, True) and
      not Taken(App.Location, '') then
      AddDir(App.Location, _('Thư mục cài đặt còn lại'));
    // 2. thư mục trùng tên ứng dụng / nhà phát hành › ứng dụng
    bases := LeftBases;
    for base in bases do
      if FindFirst(IncludeTrailingPathDelimiter(base) + '*', faAnyFile or faDirectory or faSymLink{%H-}, sr) = 0 then
      begin
        repeat
          if (sr.Name = '.') or (sr.Name = '..') or IsLinkEntry(sr.Attr) then
            Continue;
          d := IncludeTrailingPathDelimiter(base) + sr.Name;
          if (sr.Attr and faDirectory) <> 0 then
          begin
            n := NormAppName(sr.Name);
            {$IFDEF DARWIN}
            // gói macOS: com.hang.tenungdung
            if AnsiEndsText('.' + nName, LowerCase(sr.Name).Replace(' ', '')) then
              n := nName;
            {$ENDIF}
            if (n = nName) and not Taken(d, n) then
              AddDir(d, _('Trùng tên phần mềm'))
            else if (nPub <> '') and (Length(nPub) >= 3) and (n = nPub) then
            begin
              // nhà phát hành › tên phần mềm
              if FindFirst(IncludeTrailingPathDelimiter(d) + '*', faDirectory or faSymLink{%H-}, sr2) = 0 then
              begin
                repeat
                  if (sr2.Name = '.') or (sr2.Name = '..') or IsLinkEntry(sr2.Attr) or ((sr2.Attr and faDirectory) = 0) then
                    Continue;
                  sub := IncludeTrailingPathDelimiter(d) + sr2.Name;
                  if (NormAppName(sr2.Name) = nName) and not Taken(sub, nName) then
                    AddDir(sub, _('Nhà phát hành › tên phần mềm'));
                until FindNext(sr2) <> 0;
                SysUtils.FindClose(sr2);
              end;
            end;
          end
          else if AnsiEndsText('.lnk', sr.Name) and (NormAppName(ChangeFileExt(sr.Name, '')) = nName) then
            AddFile(d, _('Lối tắt còn lại'));
        until FindNext(sr) <> 0;
        SysUtils.FindClose(sr);
      end;
    {$IFDEF WINDOWS}
    // 3. khoá registry còn sót – chỉ báo
    if App.Publisher <> '' then
    begin
      RegCheck(HKEY_CURRENT_USER, 'HKCU', 'Software\' + App.Publisher + '\' + App.Name, 0);   {noi18n}
      RegCheck(HKEY_LOCAL_MACHINE, 'HKLM', 'SOFTWARE\' + App.Publisher + '\' + App.Name, KEY_WOW64_64KEY);   {noi18n}
    end;
    RegCheck(HKEY_CURRENT_USER, 'HKCU', 'Software\' + App.Name, 0);   {noi18n}
    RegCheck(HKEY_LOCAL_MACHINE, 'HKLM', 'SOFTWARE\' + App.Name, KEY_WOW64_64KEY);   {noi18n}
    RegCheck(HKEY_LOCAL_MACHINE, 'HKLM', 'SOFTWARE\WOW6432Node\' + App.Name, KEY_WOW64_64KEY);   {noi18n}
    {$ENDIF}
  finally
    names.Free;
  end;
end;

function LeftoversToResult(const L: TLeftovers; const Sel: array of Boolean): TRuleResult;
var
  i: Integer;
  lt: string;

  procedure Walk(const D: string; Depth: Integer);
  var
    sr: TSearchRec;
  begin
    if Depth > 64 then
      Exit;
    if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile or faDirectory or faSymLink{%H-}, sr) = 0 then
    begin
      repeat
        if (sr.Name = '.') or (sr.Name = '..') then
          Continue;
        if IsLinkEntry(sr.Attr) or IsExcluded(IncludeTrailingPathDelimiter(D) + sr.Name, Store.Settings.Excludes) then
          Continue   // không đi theo liên kết, tôn trọng danh sách loại trừ
        else if (sr.Attr and faDirectory) <> 0 then
          Walk(IncludeTrailingPathDelimiter(D) + sr.Name, Depth + 1)
        else
          Result.AddFile(IncludeTrailingPathDelimiter(D) + sr.Name, sr.Size);
      until FindNext(sr) <> 0;
      SysUtils.FindClose(sr);
    end;
  end;

begin
  Result := TRuleResult.Create(RuleIndex(LEFTOVER_RULE));
  for i := 0 to High(L) do
  begin
    if (i > High(Sel)) or not Sel[i] then
      Continue;
    case L[i].Kind of
      lkDir:
        // chốt chặn cuối: gốc ổ / thư mục người dùng / Program Files…; thư mục gốc là liên kết (InstallLocation là junction /
        // symlink sang ổ khác) → Walk sẽ đi vào và cách ly dữ liệu ở đích – bỏ qua
        if not ProtectedPath(L[i].Path, True) and not LinkTarget(L[i].Path, lt) then
        begin
          SetLength(Result.Bases, Length(Result.Bases) + 1);
          Result.Bases[High(Result.Bases)] := L[i].Path;
          Walk(L[i].Path, 0);
        end;
      lkFile:
        if not IsExcluded(L[i].Path, Store.Settings.Excludes) then
          Result.AddFile(L[i].Path, L[i].Bytes);
    end;
  end;
  Result.Available := Result.Count > 0;
  Result.Selected := True;
end;

{ ---------- dữ liệu mồ côi ---------- }

const
  // thư mục chung của Windows / trình điều khiển / công cụ dùng chung – không bao giờ coi là mồ côi
  ORPHAN_KEEP: array[0..29] of string = ('nvidia', 'nvidiacorporation', 'intel', 'amd', 'ati', 'realtek', 'dell', 'hp',
    'lenovo', 'asus', 'acer', 'msi', 'regid19910', 'ssh', 'comms', 'connecteddevicesplatform', 'windowsholographicdevices',
    'chocolatey', 'scoop', 'npm', 'npmcache', 'pip', 'nuget', 'docker', 'wsl', 'gradle', 'jetbrains', 'oracle', 'java',
    'packagemanagement');

function MarkOrphans(var U: TAppUses; MinDays: Integer): Integer;
{$IFDEF WINDOWS}
var
  inst: TInstalledApps;
  names: TStringList;
  i, k: Integer;
  n, d, x: string;
  skip, hit: Boolean;
begin
  Result := 0;
  inst := ListInstalled(False, nil);
  if Length(inst) < 5 then
    Exit;   // đọc danh sách không được – không đoán
  names := TStringList.Create;
  try
    for k := 0 to High(inst) do
    begin
      names.Add(NormAppName(inst[k].Name));
      names.Add(NormAppName(inst[k].Publisher));
      if inst[k].Location <> '' then
        names.Add(NormAppName(ExtractFileName(ExcludeTrailingPathDelimiter(inst[k].Location))));
    end;
    for i := 0 to High(U) do
    begin
      U[i].Orphan := False;
      if (U[i].Def >= 0) or (U[i].Newest <= 0) or (Now - U[i].Newest < MinDays) then
        Continue;
      n := NormAppName(U[i].Name);
      if Length(n) < 4 then
        Continue;
      skip := False;
      for x in ORPHAN_KEEP do
        if AnsiStartsStr(x, n) then
          skip := True;
      for d in U[i].Dirs do
        if Pos('\packages\', LowerCase(d)) > 0 then
          skip := True;   // gói Store: Windows tự dọn khi gỡ
      if skip then
        Continue;
      hit := False;
      for x in names do
        if (x <> '') and ((x = n) or ((Length(x) >= 4) and (Pos(x, n) > 0)) or ((Length(n) >= 4) and (Pos(n, x) > 0))) then
        begin
          hit := True;
          Break;
        end;
      if not hit then
      begin
        U[i].Orphan := True;
        Inc(Result);
      end;
    end;
  finally
    names.Free;
  end;
end;
{$ELSE}
var
  i: Integer;
begin
  // Linux / macOS: nhiều công cụ dòng lệnh không có trong danh sách phần mềm → dễ báo nhầm, chưa đánh dấu
  for i := 0 to High(U) do
    U[i].Orphan := False;
  Result := 0;
end;
{$ENDIF}

function OrphanToResult(const A: TAppUse): TRuleResult;
var
  L: TLeftovers;
  sel: array of Boolean;
  i: Integer;
begin
  SetLength(L, Length(A.Dirs));
  SetLength(sel, Length(A.Dirs));
  for i := 0 to High(A.Dirs) do
  begin
    L[i] := Default(TLeftover);
    L[i].Kind := lkDir;
    L[i].Path := A.Dirs[i];
    L[i].Why := _('Dữ liệu có thể mồ côi');
    DirStats(A.Dirs[i], L[i].Bytes, L[i].Files);
    sel[i] := True;
  end;
  Result := LeftoversToResult(L, sel);
end;

end.
