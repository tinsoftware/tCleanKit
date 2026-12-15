unit tck_sysapps;

{ Hệ thống: ứng dụng cài sẵn (Windows – gói Appx / MSIX) và ứng dụng khởi động cùng máy.
  - Ứng dụng cài sẵn: đọc danh sách bằng PowerShell Get-AppxPackage (chỉ đọc, tài khoản hiện tại), đối chiếu danh mục
    SysAppCatalog – mỗi mục có lời khuyên 3 mức: Gỡ được · Cân nhắc · Nên giữ (không cho gỡ). Gỡ = Remove-AppxPackage cho
    TÀI KHOẢN HIỆN TẠI (không -AllUsers, không gỡ gói "provisioned" khỏi bộ cài Windows), chỉ khi người dùng bấm; cài lại từ
    Microsoft Store (StoreLink). Không tắt dịch vụ, không sửa registry.
  - Khởi động cùng máy: CHỈ ĐỌC – Windows: khoá Run (HKCU / HKLM 64 / 32 bit), thư mục Startup, trạng thái bật / tắt theo
    StartupApproved; Linux: ~/.config/autostart, /etc/xdg/autostart; macOS: LaunchAgents. Tắt / bật trong cài đặt của hệ điều hành.
  Không phụ thuộc LCL. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TSysLevel = (slRemove, slConsider, slKeep, slOther);

  TSysAppDef = record
    Id: string;          // mã trang (bản web: /go/<id>)
    Pattern: string;     // tên gói (Name của Get-AppxPackage), chữ thường, có * – mục đầu tiên khớp thắng
    Name: string;        // tên hiển thị
    Level: TSysLevel;
    Why: string;         // lời khuyên (đã dịch)
  end;
  TSysAppDefs = array of TSysAppDef;

  TSysApp = record
    PkgName, FullName, Family, Version, Publisher, Location, Signature: string;
    Id, Name, Why: string;
    Level: TSysLevel;
    InCatalog, NonRemovable, Removed: Boolean;
    Bytes: Int64;        // thư mục cài đặt + dữ liệu (%LOCALAPPDATA%\Packages\<họ gói>); -1 = không đo được
  end;
  TSysApps = array of TSysApp;

  TStartupItem = record
    Name, Command, Where, Path: string;   // Path: tệp / khoá để mở vị trí
    Enabled: Boolean;
  end;
  TStartupItems = array of TStartupItem;

function SysAppCatalog: TSysAppDefs;
function SysLevelName(L: TSysLevel): string;
function SysLevelIcon(L: TSysLevel): string;
{ có danh sách ứng dụng cài sẵn trên hệ điều hành này không (Windows 10+) }
function SysAppsSupported: Boolean;
{ danh sách gói Appx của tài khoản hiện tại (bỏ framework / gói tài nguyên), đã gắn lời khuyên, xếp theo mức rồi dung lượng }
function ListSysApps(Measure: Boolean; Cancel: PBoolean; out Err: string): TSysApps;
{ gắn lời khuyên theo danh mục cho một gói (dùng cho bản mẫu / thử) }
procedure ClassifySysApp(var A: TSysApp; const Cat: TSysAppDefs);
function CanRemoveSysApp(const A: TSysApp): Boolean;
{ Remove-AppxPackage cho tài khoản hiện tại, rồi kiểm tra gói đã hết }
function RemoveSysApp(const A: TSysApp; out Err: string): Boolean;
{ ms-windows-store://pdp/?PFN=… – trang ứng dụng trong Microsoft Store để cài lại }
function StoreLink(const A: TSysApp): string;

function ListStartup: TStartupItems;
{ trang cài đặt "ứng dụng khởi động" của hệ điều hành (rỗng = không có) }
function StartupSettingsUrl: string;

implementation

uses
  StrUtils, fpjson, jsonparser, tck_i18n, tck_sys, tck_rules, tck_appsize, tck_relocate, tck_model, tck_assets
  {$IFDEF WINDOWS}, Windows, Registry{$ENDIF};

var
  GCat: TSysAppDefs;
  GCatLang: string;

function LevelOf(const S: string): TSysLevel;
begin
  if S = 'remove' then   {noi18n}
    Result := slRemove
  else if S = 'consider' then   {noi18n}
    Result := slConsider
  else
    Result := slKeep;
end;

{ data/sysapps.json – nhúng SYSAPPS_JSON (scripts/build-assets.sh); DataDir/sysapps.json (nếu có) ưu tiên }
function CatalogJson: string;
var
  rs: TStream;
  ss: TStringStream;
  fn: string;
begin
  Result := '';
  fn := IncludeTrailingPathDelimiter(DataDir) + 'sysapps.json';   {noi18n}
  ss := TStringStream.Create('');
  try
    if FileExists(fn) then
      try
        ss.LoadFromFile(fn);
        Result := ss.DataString;
      except
        Result := '';
      end;
    if Result = '' then
    begin
      rs := ResStream('SYSAPPS_JSON');   {noi18n}
      if rs <> nil then
        try
          ss.Size := 0;
          ss.CopyFrom(rs, 0);
          Result := ss.DataString;
        finally
          rs.Free;
        end;
    end;
  finally
    ss.Free;
  end;
end;

function SysAppCatalog: TSysAppDefs;
var
  j: TJSONData;
  arr, m: TJSONArray;
  o: TJSONObject;
  i, k, n: Integer;
  vi: Boolean;
begin
  if (GCat <> nil) and (GCatLang = CurLang) then
    Exit(GCat);
  GCat := nil;
  GCatLang := CurLang;
  vi := IsVi;
  try
    j := GetJSON(CatalogJson);
  except
    j := nil;
  end;
  if j = nil then
    Exit(GCat);
  try
    if (j.JSONType = jtObject) and (TJSONObject(j).Find('apps', arr)) then
      for i := 0 to arr.Count - 1 do
      begin
        if arr[i].JSONType <> jtObject then
          Continue;
        o := TJSONObject(arr[i]);
        if not o.Find('match', m) then
          Continue;
        for k := 0 to m.Count - 1 do
        begin
          n := Length(GCat);
          SetLength(GCat, n + 1);
          GCat[n].Id := o.Get('id', '');
          GCat[n].Pattern := LowerCase(m[k].AsString);
          GCat[n].Name := IfThen(vi, o.Get('vi', ''), o.Get('en', o.Get('vi', '')));
          GCat[n].Level := LevelOf(o.Get('level', ''));
          GCat[n].Why := IfThen(vi, o.Get('why_vi', ''), o.Get('why_en', o.Get('why_vi', '')));
        end;
      end;
  finally
    j.Free;
  end;
  Result := GCat;
end;

function SysLevelName(L: TSysLevel): string;
begin
  case L of
    slRemove: Result := _('Gỡ được');
    slConsider: Result := _('Cân nhắc');
    slKeep: Result := _('Nên giữ');
  else
    Result := _('Ngoài danh mục');
  end;
end;

function SysLevelIcon(L: TSysLevel): string;
begin
  case L of
    slRemove: Result := 'circle-check';   {noi18n}
    slConsider: Result := 'circle-alert';   {noi18n}
    slKeep: Result := 'lock';   {noi18n}
  else
    Result := 'circle-help';   {noi18n}
  end;
end;

function SysAppsSupported: Boolean;
begin
  {$IFDEF WINDOWS}
  Result := Win32MajorVersion >= 10;
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

procedure ClassifySysApp(var A: TSysApp; const Cat: TSysAppDefs);
var
  i: Integer;
  n: string;
begin
  n := LowerCase(A.PkgName);
  for i := 0 to High(Cat) do
    if WildMatch(n, Cat[i].Pattern) then
    begin
      A.InCatalog := True;
      A.Id := Cat[i].Id;
      A.Level := Cat[i].Level;
      A.Why := Cat[i].Why;
      A.Name := Cat[i].Name;
      // tên chung ("Thành phần Windows", "Công cụ Dell"…) → thêm tên gói cho dễ phân biệt
      if (Pos('*', Cat[i].Pattern) > 0) and (A.Level <> slRemove) then
        A.Name := A.Name + ' – ' + PrettyPackageName(A.PkgName);
      Break;
    end;
  if not A.InCatalog then
  begin
    A.Name := PrettyPackageName(A.PkgName);
    if SameText(A.Signature, 'System') then   {noi18n}
    begin
      A.Level := slKeep;
      A.Why := _('Ứng dụng hệ thống ngoài danh mục của tCleanKit – giữ nguyên.');
    end
    else
    begin
      A.Level := slOther;
      A.Why := _('Ngoài danh mục của tCleanKit – có thể do bạn hoặc hãng máy cài; tra cứu tên gói trước khi gỡ.');
    end;
  end;
  if A.NonRemovable then
  begin
    A.Level := slKeep;
    A.Why := _('Windows đánh dấu không gỡ được.') + ' ' + A.Why;
  end;
end;

function CanRemoveSysApp(const A: TSysApp): Boolean;
begin
  Result := SysAppsSupported and not A.NonRemovable and not A.Removed and (A.Level <> slKeep) and (A.FullName <> '');
end;

function StoreLink(const A: TSysApp): string;
begin
  Result := 'ms-windows-store://pdp/?PFN=' + A.Family;   {noi18n}
end;

{ tên gói chỉ có chữ, số, . _ - ~ (chặn chèn lệnh vào câu lệnh PowerShell) }
function SafePkg(const P: string): Boolean;
var
  c: Char;
begin
  Result := P <> '';
  for c in P do
    if not (c in ['A'..'Z', 'a'..'z', '0'..'9', '.', '_', '-', '~']) then
      Exit(False);
end;

function PowerShell(const Script: string; out Output: string; TimeoutMs: Integer): Integer;
var
  ps: string;
begin
  ps := FindTool('powershell');   {noi18n}
  if ps = '' then
  begin
    Output := _('Không tìm thấy PowerShell.');
    Exit(-1);
  end;
  // không dùng dấu nháy kép trong Script – tham số dòng lệnh Windows bao bằng nháy kép
  Result := RunCapture(ps, ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-Command',   {noi18n}
    '[Console]::OutputEncoding=[Text.Encoding]::UTF8; ' + Script], Output, TimeoutMs);   {noi18n}
end;

function CnOf(const Publisher: string): string;
var
  p, q: Integer;
begin
  Result := Publisher;
  p := Pos('CN=', Result);   {noi18n}
  if p > 0 then
  begin
    Result := Copy(Result, p + 3, MaxInt);
    q := Pos(',', Result);
    if q > 0 then
      Result := Copy(Result, 1, q - 1);
  end;
  Result := Trim(Result);
end;

procedure SortSysApps(var L: TSysApps);
var
  i, j: Integer;
  t: TSysApp;
  function Before(const A, B: TSysApp): Boolean;
  begin
    if A.Level <> B.Level then
      Exit(Ord(A.Level) < Ord(B.Level));
    if A.Bytes <> B.Bytes then
      Exit(A.Bytes > B.Bytes);
    Result := CompareText(A.Name, B.Name) < 0;
  end;
begin
  for i := 1 to High(L) do
  begin
    t := L[i];
    j := i - 1;
    while (j >= 0) and Before(t, L[j]) do
    begin
      L[j + 1] := L[j];
      Dec(j);
    end;
    L[j + 1] := t;
  end;
end;

function ListSysApps(Measure: Boolean; Cancel: PBoolean; out Err: string): TSysApps;
var
  o, ln: string;
  sl, f: TStringList;
  cat: TSysAppDefs;
  a: TSysApp;
  i, files: Integer;
  b: Int64;
  pk: string;
begin
  Result := nil;
  Err := '';
  if not SysAppsSupported then
    Exit;
  if PowerShell('Get-AppxPackage | Where-Object { -not $_.IsFramework -and -not $_.IsResourcePackage } | ' +   {noi18n}
    'ForEach-Object { $_.Name + [char]9 + $_.PackageFullName + [char]9 + $_.PackageFamilyName + [char]9 + ' +   {noi18n}
    '$_.Version + [char]9 + $_.Publisher + [char]9 + $_.InstallLocation + [char]9 + $_.NonRemovable + [char]9 + ' +   {noi18n}
    '$_.SignatureKind }', o, 120000) <> 0 then   {noi18n}
  begin
    Err := Trim(Copy(o, 1, 300));
    if Err = '' then
      Err := _('PowerShell không đọc được danh sách ứng dụng.');
    Exit;
  end;
  cat := SysAppCatalog;
  pk := IncludeTrailingPathDelimiter(EnvUtf8('LOCALAPPDATA')) + 'Packages' + PathDelim;   {noi18n}
  sl := TStringList.Create;
  f := TStringList.Create;
  try
    f.Delimiter := #9;
    f.StrictDelimiter := True;
    sl.Text := o;
    for ln in sl do
    begin
      if (Cancel <> nil) and Cancel^ then
        Break;
      f.DelimitedText := ln;
      if (f.Count < 8) or (Trim(f[0]) = '') then
        Continue;
      a := Default(TSysApp);
      a.PkgName := Trim(f[0]);
      a.FullName := Trim(f[1]);
      a.Family := Trim(f[2]);
      a.Version := Trim(f[3]);
      a.Publisher := CnOf(f[4]);
      a.Location := Trim(f[5]);
      a.NonRemovable := SameText(Trim(f[6]), 'True');   {noi18n}
      a.Signature := Trim(f[7]);
      // trùng (gói nhiều kiến trúc) – giữ một
      for i := 0 to High(Result) do
        if SameText(Result[i].PkgName, a.PkgName) then
        begin
          a.PkgName := '';
          Break;
        end;
      if a.PkgName = '' then
        Continue;
      ClassifySysApp(a, cat);
      a.Bytes := -1;
      if Measure then
      begin
        a.Bytes := 0;
        if (a.Location <> '') and DirectoryExists(a.Location) then
        begin
          DirStats(a.Location, b, files);
          Inc(a.Bytes, b);
        end;
        if (a.Family <> '') and DirectoryExists(pk + a.Family) then
        begin
          DirStats(pk + a.Family, b, files);
          Inc(a.Bytes, b);
        end;
      end;
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := a;
    end;
  finally
    f.Free;
    sl.Free;
  end;
  SortSysApps(Result);
end;

function RemoveSysApp(const A: TSysApp; out Err: string): Boolean;
var
  o: string;
  rc: Integer;
begin
  Result := False;
  Err := '';
  if not CanRemoveSysApp(A) then
  begin
    Err := _('Ứng dụng này không nên gỡ.');
    Exit;
  end;
  if not SafePkg(A.FullName) or not SafePkg(A.PkgName) then
  begin
    Err := _('Tên gói không hợp lệ.');
    Exit;
  end;
  // chỉ tài khoản hiện tại: không -AllUsers, không Remove-AppxProvisionedPackage
  rc := PowerShell('Remove-AppxPackage -Package ''' + A.FullName + ''' -ErrorAction Stop', o, 5 * 60000);   {noi18n}
  AuditLog('sysapp-remove', A.PkgName + ' rc=' + IntToStr(rc));   {noi18n}
  if rc <> 0 then
  begin
    Err := Trim(Copy(o, 1, 400));
    if Err = '' then
      Err := Format(_('Remove-AppxPackage trả mã %d.'), [rc]);
    Exit;
  end;
  // kiểm tra lại
  PowerShell('(Get-AppxPackage -Name ''' + A.PkgName + ''' | Measure-Object).Count', o, 60000);   {noi18n}
  Result := Trim(o) = '0';
  if not Result then
    Err := Format(_('%s vẫn còn – Windows không cho gỡ ứng dụng này.'), [A.Name]);
end;

{ ---------- khởi động cùng máy ---------- }

procedure AddItem(var L: TStartupItems; const Name, Cmd, Where, Path: string; Enabled: Boolean);
var
  n: Integer;
begin
  n := Length(L);
  SetLength(L, n + 1);
  L[n].Name := Name;
  L[n].Command := Cmd;
  L[n].Where := Where;
  L[n].Path := Path;
  L[n].Enabled := Enabled;
end;

{$IFDEF WINDOWS}
const
  RUN_KEY = 'Software\Microsoft\Windows\CurrentVersion\Run';   {noi18n}
  APPROVED_KEY = 'Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\';   {noi18n}

{ StartupApproved: byte đầu lẻ (03) = đã tắt trong Trình quản lý tác vụ / Cài đặt }
function Approved(const Sub, Name: string): Boolean;
var
  r: TRegistry;
  k: Integer;
  buf: array[0..11] of Byte;
begin
  Result := True;
  for k := 0 to 1 do
  begin
    r := TRegistry.Create(KEY_READ or KEY_WOW64_64KEY);
    try
      if k = 0 then
        r.RootKey := HKEY_CURRENT_USER
      else
        r.RootKey := HKEY_LOCAL_MACHINE;
      if r.OpenKeyReadOnly(APPROVED_KEY + Sub) and r.ValueExists(Name) then
        if (r.GetDataSize(Name) >= 1) and (r.ReadBinaryData(Name, buf, SizeOf(buf)) >= 1) then
          if (buf[0] and 1) = 1 then
            Result := False;
    finally
      r.Free;
    end;
  end;
end;

procedure ReadRun(var L: TStartupItems; Root: HKEY; Flags: LongWord; const Where, Sub: string);
var
  r: TRegistry;
  names: TStringList;
  n: string;
begin
  r := TRegistry.Create(KEY_READ or Flags);
  names := TStringList.Create;
  try
    r.RootKey := Root;
    if not r.OpenKeyReadOnly(RUN_KEY) then
      Exit;
    r.GetValueNames(names);
    for n in names do
      if n <> '' then
        try
          AddItem(L, n, r.ReadString(n), Where, IfThen(Root = HKEY_CURRENT_USER, 'HKCU\', 'HKLM\') + RUN_KEY,   {noi18n}
            Approved(Sub, n));
        except
        end;
  finally
    names.Free;
    r.Free;
  end;
end;

procedure ReadFolder(var L: TStartupItems; const Dir, Where: string);
var
  sr: TSearchRec;
begin
  if FindFirst(IncludeTrailingPathDelimiter(Dir) + '*', faAnyFile, sr) = 0 then
  begin
    repeat
      if (sr.Attr and faDirectory) = 0 then
        if not SameText(sr.Name, 'desktop.ini') then   {noi18n}
          AddItem(L, ChangeFileExt(sr.Name, ''), IncludeTrailingPathDelimiter(Dir) + sr.Name, Where, Dir,
            Approved('StartupFolder', sr.Name));   {noi18n}
    until FindNext(sr) <> 0;
    SysUtils.FindClose(sr);
  end;
end;
{$ENDIF}

{$IFDEF LINUX}
procedure ReadAutostart(var L: TStartupItems; const Dir, Where: string; Seen: TStringList);
var
  sr: TSearchRec;
  f: TStringList;
  ln, nm, ex: string;
  en: Boolean;
begin
  if FindFirst(IncludeTrailingPathDelimiter(Dir) + '*.desktop', faAnyFile, sr) = 0 then   {noi18n}
  begin
    f := TStringList.Create;
    try
      repeat
        if Seen.IndexOf(sr.Name) >= 0 then
          Continue;   // tệp cùng tên trong ~/.config/autostart ghi đè bản hệ thống
        Seen.Add(sr.Name);
        try
          f.LoadFromFile(IncludeTrailingPathDelimiter(Dir) + sr.Name);
        except
          Continue;
        end;
        nm := ChangeFileExt(sr.Name, '');
        ex := '';
        en := True;
        for ln in f do
        begin
          if StartsText('Name=', ln) and (nm = ChangeFileExt(sr.Name, '')) then   {noi18n}
            nm := Copy(ln, 6, MaxInt)
          else if StartsText('Exec=', ln) then   {noi18n}
            ex := Copy(ln, 6, MaxInt)
          else if SameText(Trim(ln), 'Hidden=true') or SameText(Trim(ln), 'X-GNOME-Autostart-enabled=false') then   {noi18n}
            en := False;
        end;
        AddItem(L, nm, ex, Where, IncludeTrailingPathDelimiter(Dir) + sr.Name, en);
      until FindNext(sr) <> 0;
    finally
      f.Free;
      SysUtils.FindClose(sr);
    end;
  end;
end;
{$ENDIF}

{$IFDEF DARWIN}
procedure ReadAgents(var L: TStartupItems; const Dir, Where: string);
var
  sr: TSearchRec;
begin
  if FindFirst(IncludeTrailingPathDelimiter(Dir) + '*.plist', faAnyFile, sr) = 0 then   {noi18n}
  begin
    repeat
      AddItem(L, ChangeFileExt(sr.Name, ''), '', Where, IncludeTrailingPathDelimiter(Dir) + sr.Name, True);
    until FindNext(sr) <> 0;
    SysUtils.FindClose(sr);
  end;
end;
{$ENDIF}

function ListStartup: TStartupItems;
{$IFDEF LINUX}
var
  seen: TStringList;
  cfg: string;
{$ENDIF}
begin
  Result := nil;
  {$IFDEF WINDOWS}
  ReadRun(Result, HKEY_CURRENT_USER, 0, _('Tài khoản này (Run)'), 'Run');   {noi18n}
  ReadRun(Result, HKEY_LOCAL_MACHINE, KEY_WOW64_64KEY, _('Mọi tài khoản (Run)'), 'Run');   {noi18n}
  ReadRun(Result, HKEY_LOCAL_MACHINE, KEY_WOW64_32KEY, _('Mọi tài khoản (Run, 32 bit)'), 'Run32');   {noi18n}
  ReadFolder(Result, IncludeTrailingPathDelimiter(EnvUtf8('APPDATA')) + 'Microsoft\Windows\Start Menu\Programs\Startup',   {noi18n}
    _('Thư mục Startup (tài khoản này)'));
  ReadFolder(Result, IncludeTrailingPathDelimiter(EnvUtf8('PROGRAMDATA')) + 'Microsoft\Windows\Start Menu\Programs\StartUp',   {noi18n}
    _('Thư mục Startup (mọi tài khoản)'));
  {$ENDIF}
  {$IFDEF LINUX}
  seen := TStringList.Create;
  try
    cfg := EnvUtf8('XDG_CONFIG_HOME');
    if cfg = '' then
      cfg := IncludeTrailingPathDelimiter(GetUserDir) + '.config';   {noi18n}
    ReadAutostart(Result, IncludeTrailingPathDelimiter(cfg) + 'autostart', _('Tài khoản này'), seen);   {noi18n}
    ReadAutostart(Result, '/etc/xdg/autostart', _('Hệ thống'), seen);   {noi18n}
  finally
    seen.Free;
  end;
  {$ENDIF}
  {$IFDEF DARWIN}
  ReadAgents(Result, IncludeTrailingPathDelimiter(GetUserDir) + 'Library/LaunchAgents', _('Tài khoản này'));   {noi18n}
  ReadAgents(Result, '/Library/LaunchAgents', _('Mọi tài khoản'));   {noi18n}
  {$ENDIF}
end;

function StartupSettingsUrl: string;
begin
  {$IFDEF WINDOWS}
  Result := 'ms-settings:startupapps';   {noi18n}
  {$ELSE}
  {$IFDEF DARWIN}
  Result := 'x-apple.systempreferences:com.apple.LoginItems-Settings.extension';   {noi18n}
  {$ELSE}
  Result := '';
  {$ENDIF}
  {$ENDIF}
end;

end.
