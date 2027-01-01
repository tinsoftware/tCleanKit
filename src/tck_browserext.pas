{ tCleanKit – Extension trình duyệt: liệt kê extension đã cài (Chrome / Edge / Brave / Cốc Cốc / Opera / Vivaldi / Chromium /
  Firefox) kèm dấu hiệu cần xem lại (ngoài cửa hàng, do chính sách cài, bản giải nén, quyền mọi trang, quyền nhạy cảm) và tìm
  dữ liệu còn sót của extension đã gỡ / phiên bản cũ.
  Quét CHỈ ĐỌC (tệp hồ sơ, registry chính sách chỉ đọc), không đi theo symlink / junction. Không bao giờ tự gỡ extension
  (người dùng gỡ trong trình duyệt – OpenExtManager chỉ mở trang quản lý extension), không đụng cookie / lịch sử / mật khẩu /
  dấu trang. Dọn = ExtJunkToResult → quy tắc nội bộ EXTJUNK_RULE (mức 1, cách ly, KillBase) qua tck_clean; bỏ qua trình
  duyệt đang mở. Không phụ thuộc LCL. }
unit tck_browserext;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tck_scan;

const
  EXTJUNK_RULE = 'tck.extjunk';   {noi18n}

type
  TExtBrowser = (ebChrome, ebEdge, ebBrave, ebCocCoc, ebOpera, ebVivaldi, ebChromium, ebFirefox);
  TExtFlag = (efNotStore, efPolicy, efDev, efBroadHosts, efRiskyPerms, efDisabled, efDefault);
  TExtFlags = set of TExtFlag;

  TBrowserExt = record
    Browser: TExtBrowser;
    Profile, ProfileDir: string;   // tên hiển thị của hồ sơ (Local State profile.info_cache / profiles.ini Name); thư mục hồ sơ
    Id, Name, Version, Description: string;   // tên / mô tả từ manifest (kể cả __MSG_x__ qua _locales)
    Path: string;                  // thư mục phiên bản đang dùng (Firefox: tệp .xpi); '' nếu không có trên đĩa
    Bytes: Int64;
    InstallTime: TDateTime;        // 0 = không rõ
    Enabled: Boolean;
    Flags: TExtFlags;
    Perms: string;                 // quyền đáng chú ý, cách nhau ", "
    UpdateUrl: string;
    PolicySource: string;          // khoá registry / tệp chính sách buộc cài ('' = không)
  end;
  TBrowserExts = array of TBrowserExt;

  TExtJunk = record
    Browser: TExtBrowser;
    Profile, Kind, Path, Id: string;   // Kind: 'old-version' | 'orphan-ext' | 'orphan-data'
    Bytes: Int64;
  end;
  TExtJunks = array of TExtJunk;

function ExtBrowserName(B: TExtBrowser): string;
{ trình duyệt đang mở (tck_scan.ProcessRunning) }
function BrowserRunning(B: TExtBrowser): Boolean;
{ mọi extension đã cài (bật hoặc tắt) của mọi hồ sơ; bỏ extension thành phần của trình duyệt; Cancel có thể nil }
function ListBrowserExts(Cancel: PBoolean): TBrowserExts;
{ dữ liệu còn sót: phiên bản cũ hơn bản đang dùng, thư mục Extensions/<id> không còn trong hồ sơ, dữ liệu riêng của extension
  đã gỡ; không bao giờ liệt kê gì của id còn cài (kể cả đang tắt) }
function FindExtJunk(Cancel: PBoolean): TExtJunks;
{ các mục đã chọn → kết quả của quy tắc nội bộ EXTJUNK_RULE (thư mục cả khối, KillBase); bỏ mục của trình duyệt đang mở }
function ExtJunkToResult(const J: TExtJunks; const Sel: array of Boolean): TRuleResult;
{ chữ ngắn đã dịch, VD "ngoài cửa hàng, do chính sách cài, quyền mọi trang" }
function ExtFlagText(F: TExtFlags): string;
{ trang chi tiết trên Chrome Web Store / Edge Add-ons / addons.mozilla.org ('' nếu không từ cửa hàng) }
function ExtStoreUrl(const E: TBrowserExt): string;
{ mở trình duyệt ở trang quản lý extension (gỡ / tắt do người dùng tự làm) – False nếu không tìm thấy trình duyệt }
function OpenExtManager(const E: TBrowserExt): Boolean;

implementation

uses
  {$IFDEF WINDOWS}Windows, Registry,{$ENDIF}
  {$IFDEF UNIX}BaseUnix,{$ENDIF}
  StrUtils, DateUtils, Process, fpjson, jsonparser, tck_sys, tck_i18n, tck_rules, tck_relocate, tck_model;

const
  MAX_JSON = 64 * 1024 * 1024;
  MAX_WALK = 200000;   // số mục tối đa khi đo một thư mục (bản giải nén có thể là cả dự án)
  STORE_CHROME = 'clients2.google.com/service/update2/crx';   {noi18n}
  STORE_EDGE = 'edge.microsoft.com/extensionwebstorebase/v1/crx';   {noi18n}
  STORE_OPERA1 = 'extension-updates.opera.com';   {noi18n}
  STORE_OPERA2 = 'extensions.opera.com';   {noi18n}
  { extension thành phần hay gặp (PDF, Web Store, Cast, Hangouts…) – không bao giờ coi dữ liệu của chúng là mồ côi }
  COMPONENT_IDS: array[0..8] of string = ('mhjfbmdgcfjbbpaeojofohoefgiehjai', 'ahfgeienlihckogmohjhadlkjgocpleb',
    'nkeimhogjdpnpccoofpliimaahmaaome', 'pkedcjkdefgpdelpbcmbmeomcjbeemfm', 'nmmhkkegccagdldgiimedpiccmgmieda',
    'neajdppkdcdipfabeoofebfddakdcjhd', 'gfdkimpbcpahaombhbimeihdjnejgicl', 'fignfifoniblkonapihmkfakmlgkbkcf',
    'mfehgcgbbipciphmccgaenjidiccnakn');   {noi18n}
  DATA_DIRS: array[0..2] of string = ('Local Extension Settings', 'Sync Extension Settings',
    'Managed Extension Settings');   {noi18n}

type
  TProfileRef = record
    Browser: TExtBrowser;
    Dir, Name: string;
  end;
  TProfileRefs = array of TProfileRef;

  { một extension đọc từ Preferences + Secure Preferences }
  TChromeSet = record
    Id: string;
    A, B: TJSONObject;   // Secure Preferences, Preferences (có thể nil)
  end;

{ ---------- tiện ích ---------- }

function Stopped(Cancel: PBoolean): Boolean;
begin
  Result := (Cancel <> nil) and Cancel^;
end;

function Env(const N: string): string;
begin
  Result := ExcludeTrailingPathDelimiter(EnvUtf8(N));
end;

function J(const A, B: string): string;
begin
  Result := IncludeTrailingPathDelimiter(A) + B;
end;

function ReadText(const F: string): string;
var
  fs: TFileStream;
  n: Int64;
begin
  Result := '';
  if not FileExists(F) then
    Exit;
  try
    fs := TFileStream.Create(F, fmOpenRead or fmShareDenyNone);
    try
      n := fs.Size;
      if (n <= 0) or (n > MAX_JSON) then
        Exit;
      SetLength(Result, n);
      fs.ReadBuffer(Result[1], n);
    finally
      fs.Free;
    end;
  except
    Result := '';
  end;
  // BOM UTF-8
  if Copy(Result, 1, 3) = #$EF#$BB#$BF then
    Delete(Result, 1, 3);
end;

function ReadJson(const F: string): TJSONData;
var
  t: string;
begin
  Result := nil;
  t := ReadText(F);
  if t = '' then
    Exit;
  try
    Result := GetJSON(t);
  except
    Result := nil;
  end;
end;

function JStr(O: TJSONObject; const K: string): string;
var
  d: TJSONData;
begin
  Result := '';
  if O = nil then
    Exit;
  d := O.Find(K);
  if (d <> nil) and (d.JSONType in [jtString, jtNumber, jtBoolean]) then
    Result := d.AsString;
end;

function JObj(O: TJSONObject; const K: string): TJSONObject;
var
  d: TJSONData;
begin
  Result := nil;
  if O = nil then
    Exit;
  d := O.Find(K);
  if d is TJSONObject then
    Result := TJSONObject(d);
end;

function JArr(O: TJSONObject; const K: string): TJSONArray;
var
  d: TJSONData;
begin
  Result := nil;
  if O = nil then
    Exit;
  d := O.Find(K);
  if d is TJSONArray then
    Result := TJSONArray(d);
end;

function JInt(O: TJSONObject; const K: string; Def: Int64): Int64;
var
  d: TJSONData;
begin
  Result := Def;
  if O = nil then
    Exit;
  d := O.Find(K);
  if d = nil then
    Exit;
  try
    case d.JSONType of
      jtNumber: Result := d.AsInt64;
      jtString: Result := StrToInt64Def(d.AsString, Def);
      jtBoolean: Result := Ord(d.AsBoolean);
    end;
  except
    Result := Def;
  end;
end;

function JBool(O: TJSONObject; const K: string): Boolean;
var
  d: TJSONData;
begin
  Result := False;
  if O = nil then
    Exit;
  d := O.Find(K);
  if (d <> nil) and (d.JSONType = jtBoolean) then
    Result := d.AsBoolean;
end;

procedure AddTo(var L: TStringArray; const S: string);
begin
  SetLength(L, Length(L) + 1);
  L[High(L)] := S;
end;

function InArr(const L: TStringArray; const S: string): Boolean;
var
  x: string;
begin
  for x in L do
    if x = S then
      Exit(True);
  Result := False;
end;

{ mã extension Chromium: 32 chữ a..p }
function IsChromeId(const S: string): Boolean;
var
  c: Char;
begin
  Result := Length(S) = 32;
  if Result then
    for c in S do
      if not (c in ['a'..'p']) then
        Exit(False);
end;

function IsComponentId(const S: string): Boolean;
var
  x: string;
begin
  for x in COMPONENT_IDS do
    if x = S then
      Exit(True);
  Result := False;
end;

function Excluded(const P: string): Boolean;
begin
  Result := (Store <> nil) and (Store.Settings <> nil) and IsExcluded(P, Store.Settings.Excludes);
end;

{ mục là liên kết (lstat) – không đi theo }
function EntryIsLink(const P: string): Boolean;
{$IFDEF UNIX}
var
  st: Stat;
begin
  Result := (fpLStat(PChar(ExcludeTrailingPathDelimiter(P)), st) = 0) and fpS_ISLNK(st.st_mode);
end;
{$ELSE}
var
  a: DWORD;
begin
  // Windows: thư mục reparse (junction / symlink) – tệp reparse (WOF, OneDrive) là tệp thường
  a := GetFileAttributesW(PWideChar(UnicodeString(UTF8Decode(ExcludeTrailingPathDelimiter(P)))));
  Result := (a <> INVALID_FILE_ATTRIBUTES) and ((a and FILE_ATTRIBUTE_REPARSE_POINT) <> 0) and
    ((a and FILE_ATTRIBUTE_DIRECTORY) <> 0);
end;
{$ENDIF}

{ dung lượng thư mục, không đi theo liên kết }
function TreeBytes(const D: string; Cancel: PBoolean): Int64;
var
  n: Integer;

  procedure Walk(const P: string; Depth: Integer);
  var
    sr: TSearchRec;
  begin
    if (Depth > 64) or (n > MAX_WALK) or Stopped(Cancel) then
      Exit;
    if FindFirst(J(P, '*'), faAnyFile or faDirectory or faSymLink{%H-}, sr) = 0 then
    begin
      repeat
        if (sr.Name = '.') or (sr.Name = '..') or IsLinkEntry(sr.Attr) then
          Continue;
        Inc(n);
        if (sr.Attr and faDirectory) <> 0 then
          Walk(J(P, sr.Name), Depth + 1)
        else
          Inc(Result, sr.Size);
      until (FindNext(sr) <> 0) or (n > MAX_WALK);
      SysUtils.FindClose(sr);
    end;
  end;

begin
  Result := 0;
  n := 0;
  if DirectoryExists(D) and not EntryIsLink(D) then
    Walk(D, 0);
end;

{ thư mục con thật (không liên kết) }
function SubDirs(const D: string): TStringArray;
var
  sr: TSearchRec;
begin
  Result := nil;
  if FindFirst(J(D, '*'), faAnyFile or faDirectory or faSymLink{%H-}, sr) = 0 then
  begin
    repeat
      if (sr.Name = '.') or (sr.Name = '..') or ((sr.Attr and faDirectory) = 0) or
        ((sr.Attr and faSymLink{%H-}) <> 0) then
        Continue;
      AddTo(Result, sr.Name);
    until FindNext(sr) <> 0;
    SysUtils.FindClose(sr);
  end;
end;

function IMax(A, B: Integer): Integer;
begin
  if A > B then Result := A else Result := B;
end;

{ so phiên bản "1.2.10_0" > "1.2.9_0" }
function CompareVer(const A, B: string): Integer;
var
  pa, pb: TStringArray;
  i: Integer;
  x, y: Int64;
begin
  pa := A.Replace('_', '.').Split(['.']);
  pb := B.Replace('_', '.').Split(['.']);
  for i := 0 to IMax(High(pa), High(pb)) do
  begin
    if i <= High(pa) then x := StrToInt64Def(pa[i], 0) else x := 0;
    if i <= High(pb) then y := StrToInt64Def(pb[i], 0) else y := 0;
    if x <> y then
      Exit(Ord(x > y) * 2 - 1);
  end;
  Result := 0;
end;

{ ---------- tên trình duyệt, tiến trình, nơi lưu ---------- }

function ExtBrowserName(B: TExtBrowser): string;
begin
  case B of
    ebChrome: Result := 'Google Chrome';   {noi18n}
    ebEdge: Result := 'Microsoft Edge';   {noi18n}
    ebBrave: Result := 'Brave';   {noi18n}
    ebCocCoc: Result := 'Cốc Cốc';   {noi18n}
    ebOpera: Result := 'Opera';   {noi18n}
    ebVivaldi: Result := 'Vivaldi';   {noi18n}
    ebChromium: Result := 'Chromium';   {noi18n}
  else
    Result := 'Firefox';   {noi18n}
  end;
end;

function ProcNames(B: TExtBrowser): TStringArray;
begin
  {$IF defined(WINDOWS)}
  case B of
    ebChrome, ebChromium: Result := ['chrome.exe'];   {noi18n}
    ebEdge: Result := ['msedge.exe'];   {noi18n}
    ebBrave: Result := ['brave.exe'];   {noi18n}
    ebCocCoc: Result := ['browser.exe'];   {noi18n}
    ebOpera: Result := ['opera.exe'];   {noi18n}
    ebVivaldi: Result := ['vivaldi.exe'];   {noi18n}
  else
    Result := ['firefox.exe'];   {noi18n}
  end;
  {$ELSEIF defined(DARWIN)}
  case B of
    ebChrome: Result := ['Google Chrome'];   {noi18n}
    ebEdge: Result := ['Microsoft Edge'];   {noi18n}
    ebBrave: Result := ['Brave Browser'];   {noi18n}
    ebCocCoc: Result := ['CocCoc'];   {noi18n}
    ebOpera: Result := ['Opera'];   {noi18n}
    ebVivaldi: Result := ['Vivaldi'];   {noi18n}
    ebChromium: Result := ['Chromium'];   {noi18n}
  else
    Result := ['firefox', 'Firefox'];   {noi18n}
  end;
  {$ELSE}
  case B of
    ebChrome: Result := ['chrome'];   {noi18n}
    ebEdge: Result := ['msedge'];   {noi18n}
    ebBrave: Result := ['brave'];   {noi18n}
    ebCocCoc: Result := ['coccoc', 'browser'];   {noi18n}
    ebOpera: Result := ['opera'];   {noi18n}
    ebVivaldi: Result := ['vivaldi-bin', 'vivaldi'];   {noi18n}
    ebChromium: Result := ['chromium', 'chromium-browser'];   {noi18n}
  else
    Result := ['firefox', 'firefox-bin', 'firefox-esr'];   {noi18n}
  end;
  {$ENDIF}
end;

function BrowserRunning(B: TExtBrowser): Boolean;
begin
  Result := RunningOf(ProcNames(B)) <> '';
end;

{ thư mục User Data (Opera: chính là hồ sơ) }
function ChromiumRoot(B: TExtBrowser): string;
{$IFNDEF WINDOWS}
var
  h: string;
{$ENDIF}
begin
  Result := '';
  {$IFNDEF WINDOWS}
  h := HomeDir;
  {$ENDIF}
  {$IF defined(WINDOWS)}
  case B of
    ebChrome: Result := Env('LOCALAPPDATA') + '\Google\Chrome\User Data';   {noi18n}
    ebEdge: Result := Env('LOCALAPPDATA') + '\Microsoft\Edge\User Data';   {noi18n}
    ebBrave: Result := Env('LOCALAPPDATA') + '\BraveSoftware\Brave-Browser\User Data';   {noi18n}
    ebCocCoc: Result := Env('LOCALAPPDATA') + '\CocCoc\Browser\User Data';   {noi18n}
    ebOpera: Result := Env('APPDATA') + '\Opera Software\Opera Stable';   {noi18n}
    ebVivaldi: Result := Env('LOCALAPPDATA') + '\Vivaldi\User Data';   {noi18n}
    ebChromium: Result := Env('LOCALAPPDATA') + '\Chromium\User Data';   {noi18n}
  end;
  if (Length(Result) > 0) and (Result[1] = '\') then
    Result := '';   // biến môi trường trống
  {$ELSEIF defined(DARWIN)}
  case B of
    ebChrome: Result := h + '/Library/Application Support/Google/Chrome';   {noi18n}
    ebEdge: Result := h + '/Library/Application Support/Microsoft Edge';   {noi18n}
    ebBrave: Result := h + '/Library/Application Support/BraveSoftware/Brave-Browser';   {noi18n}
    ebCocCoc: Result := h + '/Library/Application Support/CocCoc/Browser';   {noi18n}
    ebOpera: Result := h + '/Library/Application Support/com.operasoftware.Opera';   {noi18n}
    ebVivaldi: Result := h + '/Library/Application Support/Vivaldi';   {noi18n}
    ebChromium: Result := h + '/Library/Application Support/Chromium';   {noi18n}
  end;
  {$ELSE}
  case B of
    ebChrome: Result := h + '/.config/google-chrome';   {noi18n}
    ebEdge: Result := h + '/.config/microsoft-edge';   {noi18n}
    ebBrave: Result := h + '/.config/BraveSoftware/Brave-Browser';   {noi18n}
    ebCocCoc: Result := h + '/.config/coccoc';   {noi18n}
    ebOpera: Result := h + '/.config/opera';   {noi18n}
    ebVivaldi: Result := h + '/.config/vivaldi';   {noi18n}
    ebChromium: Result := h + '/.config/chromium';   {noi18n}
  end;
  if h = '' then
    Result := '';
  {$ENDIF}
end;

function ChromiumProfiles(B: TExtBrowser): TProfileRefs;
var
  root, n: string;
  ls: TJSONData;
  cache, o: TJSONObject;
  r: TProfileRef;
begin
  Result := nil;
  root := ChromiumRoot(B);
  if (root = '') or not DirectoryExists(root) or EntryIsLink(root) then
    Exit;
  if B = ebOpera then
  begin
    if FileExists(J(root, 'Preferences')) then   {noi18n}
    begin
      SetLength(Result, 1);
      Result[0].Browser := B;
      Result[0].Dir := root;
      Result[0].Name := ExtractFileName(root);
    end;
    Exit;
  end;
  ls := ReadJson(J(root, 'Local State'));   {noi18n}
  try
    cache := nil;
    if ls is TJSONObject then
      cache := JObj(JObj(TJSONObject(ls), 'profile'), 'info_cache');   {noi18n}
    for n in SubDirs(root) do
    begin
      if not ((n = 'Default') or AnsiStartsStr('Profile ', n)) then   {noi18n}
        Continue;
      if not FileExists(J(J(root, n), 'Preferences')) then   {noi18n}
        Continue;
      r.Browser := B;
      r.Dir := J(root, n);
      o := JObj(cache, n);
      r.Name := JStr(o, 'name');   {noi18n}
      if r.Name = '' then
        r.Name := n;
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := r;
    end;
  finally
    ls.Free;
  end;
end;

{ ---------- Firefox ---------- }

function FirefoxBases: TStringArray;
begin
  Result := nil;
  {$IF defined(WINDOWS)}
  if Env('APPDATA') <> '' then
    AddTo(Result, Env('APPDATA') + '\Mozilla\Firefox');   {noi18n}
  {$ELSEIF defined(DARWIN)}
  if HomeDir <> '' then
    AddTo(Result, HomeDir + '/Library/Application Support/Firefox');   {noi18n}
  {$ELSE}
  if HomeDir <> '' then
  begin
    AddTo(Result, HomeDir + '/.mozilla/firefox');   {noi18n}
    AddTo(Result, HomeDir + '/.config/mozilla/firefox');   {noi18n}
  end;
  {$ENDIF}
end;

function FirefoxProfiles: TProfileRefs;
var
  base, sec, k, v, pth, nm: string;
  sl: TStringList;
  i, p: Integer;
  rel: Boolean;

  procedure Flush;
  var
    d: string;
    x: TProfileRef;
  begin
    if (pth = '') or not AnsiStartsText('profile', sec) then   {noi18n}
      Exit;
    if rel then
      d := J(base, pth.Replace('/', PathDelim))
    else
      d := pth;
    d := ExcludeTrailingPathDelimiter(d);
    for x in Result do
      if SameText(x.Dir, d) then
        Exit;
    if not DirectoryExists(d) or EntryIsLink(d) then
      Exit;
    x.Browser := ebFirefox;
    x.Dir := d;
    x.Name := IfThen(nm <> '', nm, ExtractFileName(d));
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := x;
  end;

begin
  Result := nil;
  for base in FirefoxBases do
  begin
    if not FileExists(J(base, 'profiles.ini')) then   {noi18n}
      Continue;
    sl := TStringList.Create;
    try
      try
        sl.LoadFromFile(J(base, 'profiles.ini'));   {noi18n}
      except
        sl.Clear;
      end;
      sec := '';
      pth := '';
      nm := '';
      rel := True;
      for i := 0 to sl.Count - 1 do
      begin
        v := Trim(sl[i]);
        if (v <> '') and (v[1] = '[') then
        begin
          Flush;
          sec := Copy(v, 2, Length(v) - 2);
          pth := '';
          nm := '';
          rel := True;
          Continue;
        end;
        p := Pos('=', v);
        if p = 0 then
          Continue;
        k := Trim(Copy(v, 1, p - 1));
        v := Trim(Copy(v, p + 1, MaxInt));
        if SameText(k, 'Path') then pth := v   {noi18n}
        else if SameText(k, 'Name') then nm := v   {noi18n}
        else if SameText(k, 'IsRelative') then rel := v <> '0';   {noi18n}
      end;
      Flush;
    finally
      sl.Free;
    end;
  end;
end;

{ ---------- chính sách (chỉ đọc) ---------- }

type
  TPolicyIds = record
    Ids, Src: TStringArray;   // song song
  end;

procedure PolAdd(var P: TPolicyIds; const Id, Src: string);
begin
  if (Id = '') or InArr(P.Ids, Id) then
    Exit;
  AddTo(P.Ids, Id);
  AddTo(P.Src, Src);
end;

function PolSource(const P: TPolicyIds; const Id: string): string;
var
  i: Integer;
begin
  for i := 0 to High(P.Ids) do
    if P.Ids[i] = Id then
      Exit(P.Src[i]);
  Result := '';
end;

{ "id;updateurl" hoặc "id" }
function ForceEntryId(const S: string): string;
var
  p: Integer;
begin
  Result := Trim(S);
  p := Pos(';', Result);
  if p > 0 then
    Result := Copy(Result, 1, p - 1);
end;

// ExtensionSettings: <id> → installation_mode "force_installed" | "normal_installed"
procedure PolFromSettings(var P: TPolicyIds; O: TJSONObject; const Src: string);
var
  i: Integer;
  m: string;
begin
  if O = nil then
    Exit;
  for i := 0 to O.Count - 1 do
    if O.Items[i] is TJSONObject then
    begin
      m := JStr(TJSONObject(O.Items[i]), 'installation_mode');   {noi18n}
      if (m = 'force_installed') or (m = 'normal_installed') then   {noi18n}
        PolAdd(P, O.Names[i], Src);
    end;
end;

procedure PolFromSettingsText(var P: TPolicyIds; const Txt, Src: string);
var
  d: TJSONData;
begin
  if Trim(Txt) = '' then
    Exit;
  try
    d := GetJSON(Txt);
  except
    Exit;
  end;
  try
    if d is TJSONObject then
      PolFromSettings(P, TJSONObject(d), Src);
  finally
    d.Free;
  end;
end;

function PolicyOverride: string;
begin
  Result := Env('TCK_EXT_POLICY_DIR');   {noi18n}
end;

{ tệp *.json trong thư mục (không theo liên kết) }
function JsonFiles(const D: string): TStringArray;
var
  sr: TSearchRec;
begin
  Result := nil;
  if (D = '') or not DirectoryExists(D) then
    Exit;
  if FindFirst(J(D, '*.json'), faAnyFile or faSymLink{%H-}, sr) = 0 then   {noi18n}
  begin
    repeat
      if (sr.Attr and faDirectory) = 0 then
        AddTo(Result, J(D, sr.Name));
    until FindNext(sr) <> 0;
    SysUtils.FindClose(sr);
  end;
end;

{$IFDEF WINDOWS}
function RegValText(r: TRegistry; const N: string): string;
begin
  Result := '';
  try
    if r.GetDataType(N) in [rdString, rdExpandString] then
      Result := r.ReadString(N);
  except
    Result := '';
  end;
end;

{ HKLM + HKCU \SOFTWARE\Policies\<Key>: <List> (giá trị "id;url") và ExtensionSettings (chuỗi JSON) – CHỈ ĐỌC }
procedure PolFromRegistry(var P: TPolicyIds; const Key, List: string);
var
  r: TRegistry;
  names: TStringList;
  root: HKEY;
  rn, k, n: string;
  h: Integer;
begin
  for h := 0 to 1 do
  begin
    if h = 0 then root := HKEY_LOCAL_MACHINE else root := HKEY_CURRENT_USER;
    if h = 0 then rn := 'HKLM' else rn := 'HKCU';   {noi18n}
    r := TRegistry.Create(KEY_READ);
    names := TStringList.Create;
    try
      r.RootKey := root;
      k := 'SOFTWARE\Policies\' + Key;   {noi18n}
      if (List <> '') and r.OpenKeyReadOnly(k + '\' + List) then
      begin
        r.GetValueNames(names);
        for n in names do
          PolAdd(P, ForceEntryId(RegValText(r, n)), rn + '\' + k + '\' + List);
        r.CloseKey;
      end;
      if r.OpenKeyReadOnly(k) then
      begin
        if r.ValueExists('ExtensionSettings') then   {noi18n}
          PolFromSettingsText(P, RegValText(r, 'ExtensionSettings'), rn + '\' + k + '\ExtensionSettings');   {noi18n}
        r.CloseKey;
      end;
      if r.OpenKeyReadOnly(k + '\ExtensionSettings') then   {noi18n}
        r.CloseKey;   // dạng khoá con: hiếm, bỏ qua
    except
    end;
    names.Free;
    r.Free;
  end;
end;
{$ENDIF}

procedure PolFromChromeJson(var P: TPolicyIds; const F: string);
var
  d: TJSONData;
  a: TJSONArray;
  i: Integer;
begin
  d := ReadJson(F);
  try
    if not (d is TJSONObject) then
      Exit;
    a := JArr(TJSONObject(d), 'ExtensionInstallForcelist');   {noi18n}
    if a <> nil then
      for i := 0 to a.Count - 1 do
        if a.Items[i].JSONType = jtString then
          PolAdd(P, ForceEntryId(a.Items[i].AsString), F);
    PolFromSettings(P, JObj(TJSONObject(d), 'ExtensionSettings'), F);   {noi18n}
  finally
    d.Free;
  end;
end;

function ChromePolicy(B: TExtBrowser): TPolicyIds;
var
  d, f: string;
  dirs: TStringArray;
begin
  Result := Default(TPolicyIds);
  dirs := nil;
  if PolicyOverride <> '' then
    AddTo(dirs, PolicyOverride)
  else
  begin
    {$IF defined(WINDOWS)}
    case B of
      ebChrome: PolFromRegistry(Result, 'Google\Chrome', 'ExtensionInstallForcelist');   {noi18n}
      ebEdge: PolFromRegistry(Result, 'Microsoft\Edge', 'ExtensionInstallForcelist');   {noi18n}
      ebBrave: PolFromRegistry(Result, 'BraveSoftware\Brave', 'ExtensionInstallForcelist');   {noi18n}
      ebChromium: PolFromRegistry(Result, 'Chromium', 'ExtensionInstallForcelist');   {noi18n}
    end;
    {$ELSEIF defined(DARWIN)}
    // macOS: hồ sơ quản lý (plist) – chưa đọc
    {$ELSE}
    case B of
      ebChrome: AddTo(dirs, '/etc/opt/chrome/policies/managed');   {noi18n}
      ebEdge: AddTo(dirs, '/etc/opt/edge/policies/managed');   {noi18n}
      ebBrave: AddTo(dirs, '/etc/brave/policies/managed');   {noi18n}
      ebChromium:
      begin
        AddTo(dirs, '/etc/chromium/policies/managed');   {noi18n}
        AddTo(dirs, '/etc/chromium-browser/policies/managed');   {noi18n}
      end;
    end;
    {$ENDIF}
  end;
  for d in dirs do
    for f in JsonFiles(d) do
      PolFromChromeJson(Result, f);
end;

procedure PolFromFirefoxJson(var P: TPolicyIds; const F: string; const AllIds: TStringArray);
var
  d: TJSONData;
  pol, ex: TJSONObject;
  a: TJSONArray;
  i: Integer;
  id, s: string;
begin
  d := ReadJson(F);
  try
    if not (d is TJSONObject) then
      Exit;
    pol := JObj(TJSONObject(d), 'policies');   {noi18n}
    if pol = nil then
      Exit;
    PolFromSettings(P, JObj(pol, 'ExtensionSettings'), F);   {noi18n}
    ex := JObj(pol, 'Extensions');   {noi18n}
    a := JArr(ex, 'Locked');   {noi18n}
    if a <> nil then
      for i := 0 to a.Count - 1 do
        if a.Items[i].JSONType = jtString then
          PolAdd(P, a.Items[i].AsString, F);
    a := JArr(ex, 'Install');   {noi18n}
    if a <> nil then
      for i := 0 to a.Count - 1 do
        if a.Items[i].JSONType = jtString then
        begin
          s := a.Items[i].AsString;   // đường dẫn / địa chỉ .xpi – nhận ra nếu có mã add-on trong đó
          for id in AllIds do
            if (id <> '') and (Pos(id, s) > 0) then
              PolAdd(P, id, F);
        end;
  finally
    d.Free;
  end;
end;

function FirefoxPolicy(const AllIds: TStringArray): TPolicyIds;
var
  f, d: string;
  files, dirs: TStringArray;
  {$IFDEF WINDOWS}
  r: TRegistry;
  names: TStringList;
  n, id, v: string;
  {$ENDIF}
begin
  Result := Default(TPolicyIds);
  files := nil;
  if PolicyOverride <> '' then
    files := JsonFiles(PolicyOverride)
  else
  begin
    {$IF defined(WINDOWS)}
    dirs := [Env('ProgramFiles'), Env('ProgramFiles(x86)'), Env('ProgramW6432')];   {noi18n}
    for d in dirs do
      if d <> '' then
        AddTo(files, d + '\Mozilla Firefox\distribution\policies.json');   {noi18n}
    r := TRegistry.Create(KEY_READ);
    names := TStringList.Create;
    try
      try
        r.RootKey := HKEY_LOCAL_MACHINE;
        if r.OpenKeyReadOnly('SOFTWARE\Policies\Mozilla\Firefox') then   {noi18n}
        begin
          if r.ValueExists('ExtensionSettings') then   {noi18n}
            PolFromSettingsText(Result, RegValText(r, 'ExtensionSettings'),
              'HKLM\SOFTWARE\Policies\Mozilla\Firefox\ExtensionSettings');   {noi18n}
          r.CloseKey;
        end;
        if r.OpenKeyReadOnly('SOFTWARE\Policies\Mozilla\Firefox\Extensions\Locked') then   {noi18n}
        begin
          r.GetValueNames(names);
          for n in names do
            PolAdd(Result, Trim(RegValText(r, n)), 'HKLM\SOFTWARE\Policies\Mozilla\Firefox\Extensions\Locked');   {noi18n}
          r.CloseKey;
        end;
        names.Clear;
        if r.OpenKeyReadOnly('SOFTWARE\Policies\Mozilla\Firefox\Extensions\Install') then   {noi18n}
        begin
          r.GetValueNames(names);
          for n in names do
          begin
            v := RegValText(r, n);
            for id in AllIds do
              if (id <> '') and (Pos(id, v) > 0) then
                PolAdd(Result, id, 'HKLM\SOFTWARE\Policies\Mozilla\Firefox\Extensions\Install');   {noi18n}
          end;
          r.CloseKey;
        end;
      except
      end;
    finally
      names.Free;
      r.Free;
    end;
    {$ELSEIF defined(DARWIN)}
    AddTo(files, '/Applications/Firefox.app/Contents/Resources/distribution/policies.json');   {noi18n}
    {$ELSE}
    AddTo(files, '/etc/firefox/policies/policies.json');   {noi18n}
    dirs := ['/usr/lib/firefox', '/usr/lib64/firefox', '/usr/lib/firefox-esr', '/opt/firefox'];   {noi18n}
    for d in dirs do
      AddTo(files, d + '/distribution/policies.json');   {noi18n}
    {$ENDIF}
  end;
  for f in files do
    if FileExists(f) then
      PolFromFirefoxJson(Result, f, AllIds);
end;

{ ---------- manifest, quyền ---------- }

function IsBroadPattern(const S: string): Boolean;
var
  p: Integer;
  host: string;
begin
  if S = '<all_urls>' then   {noi18n}
    Exit(True);
  p := Pos('://', S);
  if p = 0 then
    Exit(False);
  host := Copy(S, p + 3, MaxInt);
  p := Pos('/', host);
  if p > 0 then
    host := Copy(host, 1, p - 1);
  Result := host = '*';
end;

const
  NOTABLE: array[0..18] of string = ('webRequest', 'webRequestBlocking', 'proxy', 'management', 'nativeMessaging',
    'debugger', 'cookies', 'history', 'tabs', 'downloads', 'declarativeNetRequest', 'declarativeNetRequestWithHostAccess',
    'scripting', 'privacy', 'contentSettings', 'clipboardRead', 'desktopCapture', 'browsingData', 'webNavigation');   {noi18n}
  { luôn nhạy cảm }
  RISKY: array[0..6] of string = ('proxy', 'debugger', 'management', 'nativeMessaging', 'webRequestBlocking', 'privacy',
    'contentSettings');   {noi18n}
  { nhạy cảm khi kèm quyền mọi trang }
  RISKY_BROAD: array[0..4] of string = ('cookies', 'history', 'webRequest', 'declarativeNetRequest',
    'declarativeNetRequestWithHostAccess');   {noi18n}

function InConst(const S: string; const L: array of string): Boolean;
var
  x: string;
begin
  for x in L do
    if x = S then
      Exit(True);
  Result := False;
end;

{ Perms + cờ efBroadHosts / efRiskyPerms từ danh sách quyền / mẫu trang }
procedure ApplyPerms(var E: TBrowserExt; const Perms, Hosts: TStringArray);
var
  s, lst: string;
  broad: Boolean;
begin
  broad := False;
  for s in Perms do
    if IsBroadPattern(s) then
      broad := True;
  for s in Hosts do
    if IsBroadPattern(s) then
      broad := True;
  lst := '';
  if broad then
  begin
    lst := '<all_urls>';   {noi18n}
    Include(E.Flags, efBroadHosts);
  end;
  for s in NOTABLE do
    if InArr(Perms, s) then
    begin
      lst := lst + IfThen(lst <> '', ', ', '') + s;
      if InConst(s, RISKY) or (broad and InConst(s, RISKY_BROAD)) then
        Include(E.Flags, efRiskyPerms);
    end;
  E.Perms := lst;
end;

procedure StrsOf(A: TJSONArray; var L: TStringArray);
var
  i: Integer;
begin
  if A = nil then
    Exit;
  for i := 0 to A.Count - 1 do
    if A.Items[i].JSONType = jtString then
      AddTo(L, A.Items[i].AsString);
end;

{ __MSG_key__ → _locales/<lang>/messages.json }
function ResolveMsg(const S, ExtDir, DefLocale: string): string;
var
  key, lang, l: string;
  langs: TStringArray;
  d: TJSONData;
  o, m: TJSONObject;
  i: Integer;
begin
  Result := S;
  if not (AnsiStartsStr('__MSG_', S) and AnsiEndsStr('__', S)) or (ExtDir = '') then   {noi18n}
    Exit;
  key := LowerCase(Copy(S, 7, Length(S) - 8));
  lang := CurLang;
  langs := [lang];
  if lang = 'en' then   {noi18n}
    AddTo(langs, 'en_US');   {noi18n}
  if DefLocale <> '' then
    AddTo(langs, DefLocale);
  AddTo(langs, 'en');   {noi18n}
  AddTo(langs, 'en_US');   {noi18n}
  for l in langs do
  begin
    d := ReadJson(J(J(J(ExtDir, '_locales'), l), 'messages.json'));   {noi18n}
    try
      if d is TJSONObject then
      begin
        o := TJSONObject(d);
        for i := 0 to o.Count - 1 do
          if (LowerCase(o.Names[i]) = key) and (o.Items[i] is TJSONObject) then
          begin
            m := TJSONObject(o.Items[i]);
            if JStr(m, 'message') <> '' then   {noi18n}
              Exit(JStr(m, 'message'));   {noi18n}
          end;
      end;
    finally
      d.Free;
    end;
  end;
  Result := '';
end;

{ ---------- Chromium: đọc hồ sơ ---------- }

type
  TChromeSets = array of TChromeSet;

  TChromeProfile = record
    Ok: Boolean;              // đọc được Preferences
    Sets: TChromeSets;
    DocA, DocB: TJSONData;    // giữ để giải phóng
  end;

function SetsIndex(const L: TChromeSets; const Id: string): Integer;
var
  i: Integer;
begin
  for i := 0 to High(L) do
    if L[i].Id = Id then
      Exit(i);
  Result := -1;
end;

procedure LoadSets(var P: TChromeProfile; D: TJSONData; Secure: Boolean);
var
  st: TJSONObject;
  i, k: Integer;
begin
  if not (D is TJSONObject) then
    Exit;
  st := JObj(JObj(TJSONObject(D), 'extensions'), 'settings');   {noi18n}
  if st = nil then
    Exit;
  for i := 0 to st.Count - 1 do
  begin
    if not (st.Items[i] is TJSONObject) then
      Continue;
    k := SetsIndex(P.Sets, st.Names[i]);
    if k < 0 then
    begin
      SetLength(P.Sets, Length(P.Sets) + 1);
      k := High(P.Sets);
      P.Sets[k].Id := st.Names[i];
      P.Sets[k].A := nil;
      P.Sets[k].B := nil;
    end;
    if Secure then
      P.Sets[k].A := TJSONObject(st.Items[i])
    else
      P.Sets[k].B := TJSONObject(st.Items[i]);
  end;
end;

function LoadChromeProfile(const Dir: string): TChromeProfile;
begin
  Result := Default(TChromeProfile);
  Result.DocB := ReadJson(J(Dir, 'Preferences'));   {noi18n}
  Result.DocA := ReadJson(J(Dir, 'Secure Preferences'));   {noi18n}
  Result.Ok := Result.DocB is TJSONObject;
  LoadSets(Result, Result.DocB, False);
  LoadSets(Result, Result.DocA, True);
end;

procedure FreeChromeProfile(var P: TChromeProfile);
begin
  FreeAndNil(P.DocA);
  FreeAndNil(P.DocB);
  P.Sets := nil;
end;

{ giá trị của khoá: Secure Preferences trước, rồi Preferences }
function SFind(const S: TChromeSet; const K: string): TJSONData;
begin
  Result := nil;
  if S.A <> nil then
    Result := S.A.Find(K);
  if (Result = nil) and (S.B <> nil) then
    Result := S.B.Find(K);
end;

function SStr(const S: TChromeSet; const K: string): string;
var
  d: TJSONData;
begin
  d := SFind(S, K);
  if (d <> nil) and (d.JSONType in [jtString, jtNumber, jtBoolean]) then
    Result := d.AsString
  else
    Result := '';
end;

function SInt(const S: TChromeSet; const K: string; Def: Int64): Int64;
var
  d: TJSONData;
begin
  Result := Def;
  d := SFind(S, K);
  if d = nil then
    Exit;
  try
    case d.JSONType of
      jtNumber: Result := d.AsInt64;
      jtString: Result := StrToInt64Def(d.AsString, Def);
    end;
  except
    Result := Def;
  end;
end;

function SBool(const S: TChromeSet; const K: string): Boolean;
var
  d: TJSONData;
begin
  d := SFind(S, K);
  Result := (d <> nil) and (d.JSONType = jtBoolean) and d.AsBoolean;
end;

{ state 2 = người dùng đã gỡ extension cài từ ngoài (chỉ còn dấu để không cài lại) }
function SetInstalled(const S: TChromeSet): Boolean;
begin
  Result := SInt(S, 'state', 1) <> 2;   {noi18n}
end;

function SetEnabled(const S: TChromeSet): Boolean;
var
  d: TJSONData;
begin
  Result := SInt(S, 'state', 1) = 1;   {noi18n}
  d := SFind(S, 'disable_reasons');   {noi18n}
  if d <> nil then
    case d.JSONType of
      jtArray: if TJSONArray(d).Count > 0 then Result := False;
      jtNumber: if d.AsInt64 <> 0 then Result := False;
    end;
end;

{ phiên bản đang dùng (tên thư mục trong Extensions/<id>) – '' nếu không chắc }
function InUseVersion(const S: TChromeSet; const ExtIdDir: string): string;
var
  p, v, n: string;
  k: Integer;
begin
  Result := '';
  p := SStr(S, 'path').Replace('\', '/');   {noi18n}
  k := Pos('/', p);
  if (k > 0) and (Copy(p, 1, k - 1) = S.Id) then
    Exit(Copy(p, k + 1, MaxInt));
  v := '';
  if SFind(S, 'manifest') is TJSONObject then   {noi18n}
    v := JStr(TJSONObject(SFind(S, 'manifest')), 'version');   {noi18n}
  if (v <> '') and DirectoryExists(ExtIdDir) then
    for n in SubDirs(ExtIdDir) do
      if (n = v) or AnsiStartsStr(v + '_', n) then
        Exit(n);
end;

function NewestVersion(const ExtIdDir: string): string;
var
  n: string;
begin
  Result := '';
  for n in SubDirs(ExtIdDir) do
    if FileExists(J(J(ExtIdDir, n), 'manifest.json')) and ((Result = '') or (CompareVer(n, Result) > 0)) then   {noi18n}
      Result := n;
end;

function IsStoreUrl(const U: string): Boolean;
begin
  Result := (Pos(STORE_CHROME, U) > 0) or (Pos(STORE_EDGE, U) > 0) or (Pos(STORE_OPERA1, U) > 0) or
    (Pos(STORE_OPERA2, U) > 0);
end;

function ChromeInstallTime(const S: TChromeSet): TDateTime;
var
  us: Int64;
begin
  Result := 0;
  us := StrToInt64Def(SStr(S, 'install_time'), 0);   {noi18n}
  if us <= 0 then
    us := StrToInt64Def(SStr(S, 'first_install_time'), 0);   {noi18n}
  if us > 11644473600000000 then
    try
      Result := UnixToDateTime(us div 1000000 - 11644473600);
    except
      Result := 0;
    end;
end;

procedure ListChromium(const Pr: TProfileRef; var L: TBrowserExts; Cancel: PBoolean);
var
  cp: TChromeProfile;
  pol: TPolicyIds;
  i, loc: Integer;
  s: TChromeSet;
  e: TBrowserExt;
  extDir, ver, mdir, dl, p: string;
  man: TJSONData;
  mo: TJSONObject;
  perms, hosts: TStringArray;
  cs: TJSONArray;
  k: Integer;
begin
  cp := LoadChromeProfile(Pr.Dir);
  try
    if Length(cp.Sets) = 0 then
      Exit;
    pol := ChromePolicy(Pr.Browser);
    extDir := J(Pr.Dir, 'Extensions');   {noi18n}
    for i := 0 to High(cp.Sets) do
    begin
      if Stopped(Cancel) then
        Exit;
      s := cp.Sets[i];
      if not IsChromeId(s.Id) or not SetInstalled(s) then
        Continue;
      loc := SInt(s, 'location', -1);   {noi18n}
      if (loc = 5) or (loc = 10) or ((loc < 0) and (SStr(s, 'path') = '') and not (SFind(s, 'manifest') is TJSONObject)) then   {noi18n}
        Continue;   // thành phần của trình duyệt / mục thiếu thông tin
      e := Default(TBrowserExt);
      e.Browser := Pr.Browser;
      e.Profile := Pr.Name;
      e.ProfileDir := Pr.Dir;
      e.Id := s.Id;
      e.Enabled := SetEnabled(s);
      e.InstallTime := ChromeInstallTime(s);
      // thư mục manifest
      mdir := '';
      if (loc = 4) or (loc = 8) then   // 4 bản giải nén, 8 --load-extension
      begin
        p := SStr(s, 'path');   {noi18n}
        if (p <> '') and DirectoryExists(p) and not EntryIsLink(p) then
          mdir := ExcludeTrailingPathDelimiter(p);
        Include(e.Flags, efDev);
      end
      else
      begin
        ver := InUseVersion(s, J(extDir, s.Id));
        if ver = '' then
          ver := NewestVersion(J(extDir, s.Id));
        if (ver <> '') and DirectoryExists(J(J(extDir, s.Id), ver)) and not EntryIsLink(J(extDir, s.Id)) then
          mdir := J(J(extDir, s.Id), ver);
      end;
      e.Path := mdir;
      man := nil;
      if mdir <> '' then
        man := ReadJson(J(mdir, 'manifest.json'));   {noi18n}
      try
        mo := nil;
        if man is TJSONObject then
          mo := TJSONObject(man)
        else if SFind(s, 'manifest') is TJSONObject then   {noi18n}
          mo := TJSONObject(SFind(s, 'manifest'));   {noi18n}
        dl := JStr(mo, 'default_locale');   {noi18n}
        e.Name := ResolveMsg(JStr(mo, 'name'), mdir, dl);   {noi18n}
        e.Description := ResolveMsg(JStr(mo, 'description'), mdir, dl);   {noi18n}
        if e.Name = '' then
          e.Name := ResolveMsg(JStr(mo, 'short_name'), mdir, dl);   {noi18n}
        if e.Name = '' then
          e.Name := e.Id;
        e.Version := JStr(mo, 'version');   {noi18n}
        e.UpdateUrl := JStr(mo, 'update_url');   {noi18n}
        perms := nil;
        hosts := nil;
        StrsOf(JArr(mo, 'permissions'), perms);   {noi18n}
        StrsOf(JArr(mo, 'host_permissions'), hosts);   {noi18n}
        cs := JArr(mo, 'content_scripts');   {noi18n}
        if cs <> nil then
          for k := 0 to cs.Count - 1 do
            if cs.Items[k] is TJSONObject then
              StrsOf(JArr(TJSONObject(cs.Items[k]), 'matches'), hosts);   {noi18n}
        ApplyPerms(e, perms, hosts);
      finally
        man.Free;
      end;
      if e.UpdateUrl = '' then
        e.UpdateUrl := SStr(s, 'update_url');   {noi18n}
      if (loc <> 4) and (loc <> 8) and not IsStoreUrl(e.UpdateUrl) then
        Include(e.Flags, efNotStore);
      if SBool(s, 'was_installed_by_default') then   {noi18n}
        Include(e.Flags, efDefault);
      if not e.Enabled then
        Include(e.Flags, efDisabled);
      e.PolicySource := PolSource(pol, e.Id);
      if (e.PolicySource <> '') or (loc = 7) or (loc = 9) then   // 7 / 9: EXTERNAL_POLICY(_DOWNLOAD)
      begin
        Include(e.Flags, efPolicy);
        if e.PolicySource = '' then
          e.PolicySource := 'policy';   {noi18n}
      end;
      if mdir <> '' then
        e.Bytes := TreeBytes(mdir, Cancel);
      SetLength(L, Length(L) + 1);
      L[High(L)] := e;
    end;
  finally
    FreeChromeProfile(cp);
  end;
end;

{ ---------- Firefox: đọc hồ sơ ---------- }

function FxSkipLocation(const Loc: string): Boolean;
begin
  // add-on hệ thống / dựng sẵn của Firefox (app-system-local / app-system-share: phần mềm khác cài cho mọi người – vẫn liệt kê)
  Result := (Loc = 'app-system-defaults') or (Loc = 'app-builtin') or (Loc = 'app-system-addons');   {noi18n}
end;

function FxIsStore(const Src: string): Boolean;
begin
  Result := AnsiStartsText('https://addons.mozilla.org/', Src) or AnsiStartsText('https://addons.cdn.mozilla.net/', Src);   {noi18n}
end;

{ danh sách add-on (mọi loại) trong extensions.json; nil nếu không đọc được }
function FxAddons(const Dir: string; out Doc: TJSONData): TJSONArray;
begin
  Result := nil;
  Doc := ReadJson(J(Dir, 'extensions.json'));   {noi18n}
  if Doc is TJSONObject then
    Result := JArr(TJSONObject(Doc), 'addons');   {noi18n}
end;

procedure ListFirefox(const Pr: TProfileRef; var L: TBrowserExts; Cancel: PBoolean);
var
  doc: TJSONData;
  a, la: TJSONArray;
  o, dl, up, lo: TJSONObject;
  i, k: Integer;
  e: TBrowserExt;
  loc, src, nm, ds: string;
  ids, perms, hosts, langs: TStringArray;
  pol: TPolicyIds;
  ms: Int64;
begin
  a := FxAddons(Pr.Dir, doc);
  try
    if a = nil then
      Exit;
    ids := nil;
    for i := 0 to a.Count - 1 do
      if a.Items[i] is TJSONObject then
        AddTo(ids, JStr(TJSONObject(a.Items[i]), 'id'));   {noi18n}
    pol := FirefoxPolicy(ids);
    for i := 0 to a.Count - 1 do
    begin
      if Stopped(Cancel) then
        Exit;
      if not (a.Items[i] is TJSONObject) then
        Continue;
      o := TJSONObject(a.Items[i]);
      loc := JStr(o, 'location');   {noi18n}
      if (JStr(o, 'type') <> 'extension') or FxSkipLocation(loc) or JBool(o, 'isBuiltin') or JBool(o, 'isSystem') then   {noi18n}
        Continue;
      e := Default(TBrowserExt);
      e.Browser := ebFirefox;
      e.Profile := Pr.Name;
      e.ProfileDir := Pr.Dir;
      e.Id := JStr(o, 'id');   {noi18n}
      e.Version := JStr(o, 'version');   {noi18n}
      dl := JObj(o, 'defaultLocale');   {noi18n}
      nm := JStr(dl, 'name');   {noi18n}
      ds := JStr(dl, 'description');   {noi18n}
      la := JArr(o, 'locales');   {noi18n}
      if la <> nil then
        for k := 0 to la.Count - 1 do
          if la.Items[k] is TJSONObject then
          begin
            lo := TJSONObject(la.Items[k]);
            langs := nil;
            StrsOf(JArr(lo, 'locales'), langs);   {noi18n}
            if InArr(langs, CurLang) and (JStr(lo, 'name') <> '') then   {noi18n}
            begin
              nm := JStr(lo, 'name');   {noi18n}
              if JStr(lo, 'description') <> '' then   {noi18n}
                ds := JStr(lo, 'description');   {noi18n}
            end;
          end;
      e.Name := IfThen(nm <> '', nm, e.Id);
      e.Description := ds;
      e.Enabled := JBool(o, 'active') and not JBool(o, 'userDisabled');   {noi18n}
      ms := JInt(o, 'installDate', 0);   {noi18n}
      if ms > 0 then
        try
          e.InstallTime := UnixToDateTime(ms div 1000);
        except
          e.InstallTime := 0;
        end;
      e.Path := JStr(o, 'path');   {noi18n}
      if (e.Path <> '') and EntryIsLink(e.Path) then
        e.Path := '';
      if FileExists(e.Path) then
        e.Bytes := FileSizeOf(e.Path)
      else if DirectoryExists(e.Path) then
        e.Bytes := TreeBytes(e.Path, Cancel)
      else
        e.Path := '';
      src := JStr(o, 'sourceURI');   {noi18n}
      e.UpdateUrl := JStr(o, 'updateURL');   {noi18n}
      if loc = 'app-temporary' then   {noi18n}
        Include(e.Flags, efDev)
      else if not FxIsStore(src) then
        Include(e.Flags, efNotStore);
      if not e.Enabled then
        Include(e.Flags, efDisabled);
      e.PolicySource := PolSource(pol, e.Id);
      if e.PolicySource <> '' then
        Include(e.Flags, efPolicy);
      up := JObj(o, 'userPermissions');   {noi18n}
      perms := nil;
      hosts := nil;
      StrsOf(JArr(up, 'permissions'), perms);   {noi18n}
      StrsOf(JArr(up, 'origins'), hosts);   {noi18n}
      ApplyPerms(e, perms, hosts);
      SetLength(L, Length(L) + 1);
      L[High(L)] := e;
    end;
  finally
    doc.Free;
  end;
end;

function AllProfiles: TProfileRefs;
var
  b: TExtBrowser;
  p: TProfileRef;
begin
  Result := nil;
  for b := ebChrome to ebChromium do
    for p in ChromiumProfiles(b) do
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := p;
    end;
  for p in FirefoxProfiles do
  begin
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := p;
  end;
end;

function ListBrowserExts(Cancel: PBoolean): TBrowserExts;
var
  p: TProfileRef;
begin
  Result := nil;
  for p in AllProfiles do
  begin
    if Stopped(Cancel) then
      Break;
    if p.Browser = ebFirefox then
      ListFirefox(p, Result, Cancel)
    else
      ListChromium(p, Result, Cancel);
  end;
end;

{ ---------- rác ---------- }

procedure AddJunk(var L: TExtJunks; const Pr: TProfileRef; const Kind, Path, Id: string; Cancel: PBoolean);
var
  x: TExtJunk;
begin
  if EntryIsLink(Path) or Excluded(Path) then
    Exit;
  x.Browser := Pr.Browser;
  x.Profile := Pr.Name;
  x.Kind := Kind;
  x.Path := ExcludeTrailingPathDelimiter(Path);
  x.Id := Id;
  if DirectoryExists(Path) then
    x.Bytes := TreeBytes(Path, Cancel)
  else
    x.Bytes := FileSizeOf(Path);
  SetLength(L, Length(L) + 1);
  L[High(L)] := x;
end;

procedure JunkChromium(const Pr: TProfileRef; var L: TExtJunks; Cancel: PBoolean);
var
  cp: TChromeProfile;
  known: TStringArray;   // mọi id còn trong hồ sơ – không bao giờ đụng
  i, k: Integer;
  extDir, id, v, use, d, n: string;
begin
  cp := LoadChromeProfile(Pr.Dir);
  try
    if not cp.Ok then
      Exit;   // không đọc được Preferences – không đoán
    known := nil;
    for i := 0 to High(cp.Sets) do
      if SetInstalled(cp.Sets[i]) then
        AddTo(known, cp.Sets[i].Id);
    extDir := J(Pr.Dir, 'Extensions');   {noi18n}
    if DirectoryExists(extDir) and not EntryIsLink(extDir) then
      for id in SubDirs(extDir) do
      begin
        if Stopped(Cancel) then
          Exit;
        if not IsChromeId(id) or IsComponentId(id) then
          Continue;   // "Temp", thư mục lạ
        if not InArr(known, id) then
        begin
          AddJunk(L, Pr, 'orphan-ext', J(extDir, id), id, Cancel);   {noi18n}
          Continue;
        end;
        k := SetsIndex(cp.Sets, id);
        if (SInt(cp.Sets[k], 'location', 0) in [4, 8]) or (SFind(cp.Sets[k], 'delayed_install_info') <> nil) then   {noi18n}
          Continue;   // bản giải nén / đang chờ cập nhật – không đụng
        use := InUseVersion(cp.Sets[k], J(extDir, id));
        if use = '' then
          Continue;   // không chắc bản đang dùng
        for v in SubDirs(J(extDir, id)) do
          if (v <> use) and (CompareVer(v, use) < 0) then
            AddJunk(L, Pr, 'old-version', J(J(extDir, id), v), id, Cancel);   {noi18n}
      end;
    // dữ liệu riêng của extension đã gỡ
    for n in DATA_DIRS do
    begin
      d := J(Pr.Dir, n);
      if not DirectoryExists(d) or EntryIsLink(d) then
        Continue;
      for id in SubDirs(d) do
        if IsChromeId(id) and not IsComponentId(id) and not InArr(known, id) then
          AddJunk(L, Pr, 'orphan-data', J(d, id), id, Cancel);   {noi18n}
    end;
    d := J(Pr.Dir, 'IndexedDB');   {noi18n}
    if DirectoryExists(d) and not EntryIsLink(d) then
      for n in SubDirs(d) do
      begin
        // chrome-extension_<id>_0.indexeddb.leveldb | .blob
        if not AnsiStartsStr('chrome-extension_', n) then   {noi18n}
          Continue;
        id := Copy(n, 18, 32);
        v := Copy(n, 50, MaxInt);
        if IsChromeId(id) and not IsComponentId(id) and not InArr(known, id) and
          ((v = '_0.indexeddb.leveldb') or (v = '_0.indexeddb.blob')) then   {noi18n}
          AddJunk(L, Pr, 'orphan-data', J(d, n), id, Cancel);   {noi18n}
      end;
  finally
    FreeChromeProfile(cp);
  end;
end;

procedure JunkFirefox(const Pr: TProfileRef; var L: TExtJunks; Cancel: PBoolean);
var
  doc: TJSONData;
  a: TJSONArray;
  ids: TStringArray;
  i: Integer;
  d, n, id: string;
  sr: TSearchRec;
begin
  a := FxAddons(Pr.Dir, doc);
  try
    if a = nil then
      Exit;   // không đọc được extensions.json – không đoán
    ids := nil;
    for i := 0 to a.Count - 1 do
      if a.Items[i] is TJSONObject then
        AddTo(ids, JStr(TJSONObject(a.Items[i]), 'id'));   {noi18n}
    d := J(Pr.Dir, 'extensions');   {noi18n}
    if DirectoryExists(d) and not EntryIsLink(d) then
      if FindFirst(J(d, '*.xpi'), faAnyFile or faSymLink{%H-}, sr) = 0 then   {noi18n}
      begin
        repeat
          if Stopped(Cancel) then
            Break;
          if ((sr.Attr and (faDirectory or faSymLink{%H-})) <> 0) then
            Continue;
          id := ChangeFileExt(sr.Name, '');
          if (id <> '') and not InArr(ids, id) then
            AddJunk(L, Pr, 'orphan-ext', J(d, sr.Name), id, Cancel);   {noi18n}
        until FindNext(sr) <> 0;
        SysUtils.FindClose(sr);
      end;
    d := J(Pr.Dir, 'browser-extension-data');   {noi18n}
    if DirectoryExists(d) and not EntryIsLink(d) then
      for n in SubDirs(d) do
        if not InArr(ids, n) then
          AddJunk(L, Pr, 'orphan-data', J(d, n), n, Cancel);   {noi18n}
  finally
    doc.Free;
  end;
end;

function FindExtJunk(Cancel: PBoolean): TExtJunks;
var
  p: TProfileRef;
begin
  Result := nil;
  for p in AllProfiles do
  begin
    if Stopped(Cancel) then
      Break;
    if p.Browser = ebFirefox then
      JunkFirefox(p, Result, Cancel)
    else
      JunkChromium(p, Result, Cancel);
  end;
end;

function ExtJunkToResult(const J: TExtJunks; const Sel: array of Boolean): TRuleResult;
var
  running: array[TExtBrowser] of Integer;   // -1 chưa hỏi · 0 · 1

  procedure Walk(const D: string; Depth: Integer);
  var
    sr: TSearchRec;
    p: string;
  begin
    if Depth > 64 then
      Exit;
    if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile or faDirectory or faSymLink{%H-}, sr) = 0 then
    begin
      repeat
        if (sr.Name = '.') or (sr.Name = '..') then
          Continue;
        p := IncludeTrailingPathDelimiter(D) + sr.Name;
        if IsLinkEntry(sr.Attr) or ((sr.Attr and faSymLink{%H-}) <> 0) or Excluded(p) then
          Continue;   // không đi theo liên kết, tôn trọng danh sách loại trừ
        if (sr.Attr and faDirectory) <> 0 then
          Walk(p, Depth + 1)
        else
          Result.AddFile(p, sr.Size);
      until FindNext(sr) <> 0;
      SysUtils.FindClose(sr);
    end;
  end;

var
  b: TExtBrowser;
  i: Integer;
  p: string;
begin
  Result := TRuleResult.Create(RuleIndex(EXTJUNK_RULE));
  for b := Low(TExtBrowser) to High(TExtBrowser) do
    running[b] := -1;
  for i := 0 to High(J) do
  begin
    if (i > High(Sel)) or not Sel[i] then
      Continue;
    b := J[i].Browser;
    if running[b] < 0 then
      running[b] := Ord(BrowserRunning(b));
    if running[b] = 1 then
    begin
      if Pos(ExtBrowserName(b), Result.Running) = 0 then
        Result.Running := Result.Running + IfThen(Result.Running <> '', ', ', '') + ExtBrowserName(b);
      Continue;   // trình duyệt đang mở – bỏ qua
    end;
    p := J[i].Path;
    if (p = '') or EntryIsLink(p) or Excluded(p) or ProtectedPath(p, True) then
      Continue;
    if DirectoryExists(p) then
    begin
      SetLength(Result.Bases, Length(Result.Bases) + 1);
      Result.Bases[High(Result.Bases)] := p;
      Walk(p, 0);
    end
    else if FileExists(p) then
      Result.AddFile(p, FileSizeOf(p));
  end;
  Result.Available := Result.Count > 0;
  Result.Selected := True;
end;

{ ---------- hiển thị, mở trình duyệt ---------- }

function ExtFlagText(F: TExtFlags): string;

  procedure Add(const S: string);
  begin
    if Result <> '' then
      Result := Result + ', ';
    Result := Result + S;
  end;

begin
  Result := '';
  if efPolicy in F then Add(_('do chính sách cài'));
  if efNotStore in F then Add(_('ngoài cửa hàng'));
  if efDev in F then Add(_('bản giải nén (nhà phát triển)'));
  if efBroadHosts in F then Add(_('quyền mọi trang'));
  if efRiskyPerms in F then Add(_('quyền nhạy cảm'));
  if efDisabled in F then Add(_('đang tắt'));
  if efDefault in F then Add(_('cài sẵn'));
end;

function UrlEnc(const S: string): string;
var
  c: Char;
begin
  Result := '';
  for c in S do
    if c in ['A'..'Z', 'a'..'z', '0'..'9', '.', '-', '_', '~'] then
      Result := Result + c
    else
      Result := Result + '%' + IntToHex(Ord(c), 2);
end;

function ExtStoreUrl(const E: TBrowserExt): string;
begin
  Result := '';
  if (efDev in E.Flags) or (efNotStore in E.Flags) or (E.Id = '') then
    Exit;
  if E.Browser = ebFirefox then
    Result := 'https://addons.mozilla.org/firefox/addon/' + UrlEnc(E.Id) + '/'   {noi18n}
  else if Pos(STORE_EDGE, E.UpdateUrl) > 0 then
    Result := 'https://microsoftedge.microsoft.com/addons/detail/' + E.Id   {noi18n}
  else if Pos(STORE_CHROME, E.UpdateUrl) > 0 then
    Result := 'https://chromewebstore.google.com/detail/' + E.Id;   {noi18n}
end;

{$IFDEF WINDOWS}
function AppPath(const Exe: string): string;
var
  r: TRegistry;
  root: HKEY;
  h: Integer;
begin
  Result := '';
  for h := 0 to 1 do
  begin
    if h = 0 then root := HKEY_CURRENT_USER else root := HKEY_LOCAL_MACHINE;
    r := TRegistry.Create(KEY_READ);
    try
      try
        r.RootKey := root;
        if r.OpenKeyReadOnly('SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\' + Exe) then   {noi18n}
        begin
          Result := Trim(RegValText(r, '')).Replace('"', '');
          r.CloseKey;
        end;
      except
        Result := '';
      end;
    finally
      r.Free;
    end;
    if (Result <> '') and FileExists(Result) then
      Exit;
    Result := '';
  end;
end;
{$ENDIF}

function BrowserExe(B: TExtBrowser): string;
var
  c: string;
  cands: TStringArray;
  {$IFDEF WINDOWS}
  pf, pf86, la: string;
  {$ENDIF}
begin
  Result := '';
  cands := nil;
  {$IF defined(WINDOWS)}
  pf := Env('ProgramFiles');   {noi18n}
  pf86 := Env('ProgramFiles(x86)');   {noi18n}
  la := Env('LOCALAPPDATA');   {noi18n}
  case B of
    ebChrome:
    begin
      Result := AppPath('chrome.exe');   {noi18n}
      cands := [pf + '\Google\Chrome\Application\chrome.exe', pf86 + '\Google\Chrome\Application\chrome.exe',
        la + '\Google\Chrome\Application\chrome.exe'];   {noi18n}
    end;
    ebEdge:
    begin
      Result := AppPath('msedge.exe');   {noi18n}
      cands := [pf86 + '\Microsoft\Edge\Application\msedge.exe', pf + '\Microsoft\Edge\Application\msedge.exe'];   {noi18n}
    end;
    ebBrave:
    begin
      Result := AppPath('brave.exe');   {noi18n}
      cands := [pf + '\BraveSoftware\Brave-Browser\Application\brave.exe',
        la + '\BraveSoftware\Brave-Browser\Application\brave.exe'];   {noi18n}
    end;
    ebCocCoc:
      cands := [pf + '\CocCoc\Browser\Application\browser.exe', pf86 + '\CocCoc\Browser\Application\browser.exe',
        la + '\CocCoc\Browser\Application\browser.exe'];   {noi18n}
    ebOpera:
    begin
      Result := AppPath('opera.exe');   {noi18n}
      cands := [la + '\Programs\Opera\opera.exe', pf + '\Opera\opera.exe'];   {noi18n}
    end;
    ebVivaldi:
    begin
      Result := AppPath('vivaldi.exe');   {noi18n}
      cands := [la + '\Vivaldi\Application\vivaldi.exe', pf + '\Vivaldi\Application\vivaldi.exe'];   {noi18n}
    end;
    ebChromium:
      cands := [la + '\Chromium\Application\chrome.exe'];   {noi18n}
    ebFirefox:
    begin
      Result := AppPath('firefox.exe');   {noi18n}
      cands := [pf + '\Mozilla Firefox\firefox.exe', pf86 + '\Mozilla Firefox\firefox.exe'];   {noi18n}
    end;
  end;
  if Result <> '' then
    Exit;
  for c in cands do
    if (c <> '') and (c[1] <> '\') and FileExists(c) then
      Exit(c);
  {$ELSEIF defined(DARWIN)}
  case B of
    ebChrome: cands := ['/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'];   {noi18n}
    ebEdge: cands := ['/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge'];   {noi18n}
    ebBrave: cands := ['/Applications/Brave Browser.app/Contents/MacOS/Brave Browser'];   {noi18n}
    ebCocCoc: cands := ['/Applications/CocCoc.app/Contents/MacOS/CocCoc'];   {noi18n}
    ebOpera: cands := ['/Applications/Opera.app/Contents/MacOS/Opera'];   {noi18n}
    ebVivaldi: cands := ['/Applications/Vivaldi.app/Contents/MacOS/Vivaldi'];   {noi18n}
    ebChromium: cands := ['/Applications/Chromium.app/Contents/MacOS/Chromium'];   {noi18n}
    ebFirefox: cands := ['/Applications/Firefox.app/Contents/MacOS/firefox'];   {noi18n}
  end;
  for c in cands do
    if FileExists(c) then
      Exit(c);
  {$ELSE}
  case B of
    ebChrome: cands := ['google-chrome', 'google-chrome-stable'];   {noi18n}
    ebEdge: cands := ['microsoft-edge', 'microsoft-edge-stable'];   {noi18n}
    ebBrave: cands := ['brave-browser', 'brave'];   {noi18n}
    ebCocCoc: cands := ['coccoc-browser', 'coccoc'];   {noi18n}
    ebOpera: cands := ['opera'];   {noi18n}
    ebVivaldi: cands := ['vivaldi', 'vivaldi-stable'];   {noi18n}
    ebChromium: cands := ['chromium', 'chromium-browser'];   {noi18n}
    ebFirefox: cands := ['firefox', 'firefox-esr'];   {noi18n}
  end;
  for c in cands do
  begin
    Result := FindTool(c);
    if Result <> '' then
      Exit;
  end;
  {$ENDIF}
  Result := '';
end;

function OpenExtManager(const E: TBrowserExt): Boolean;
var
  exe, url: string;
  pr: TProcess;
begin
  Result := False;
  exe := BrowserExe(E.Browser);
  if exe = '' then
    Exit;
  case E.Browser of
    ebEdge: url := 'edge://extensions/?id=' + E.Id;   {noi18n}
    ebBrave: url := 'brave://extensions/?id=' + E.Id;   {noi18n}
    ebOpera: url := 'opera://extensions/?id=' + E.Id;   {noi18n}
    ebVivaldi: url := 'vivaldi://extensions/?id=' + E.Id;   {noi18n}
    ebFirefox: url := 'about:addons';   {noi18n}
  else
    url := 'chrome://extensions/?id=' + E.Id;   {noi18n}
  end;
  if (E.Id = '') and (E.Browser <> ebFirefox) then
    url := Copy(url, 1, Pos('?', url) - 1);
  pr := TProcess.Create(nil);
  try
    pr.Executable := exe;
    if (E.Browser <> ebFirefox) and (E.Browser <> ebOpera) and (E.ProfileDir <> '') then
      pr.Parameters.Add('--profile-directory=' + ExtractFileName(ExcludeTrailingPathDelimiter(E.ProfileDir)));   {noi18n}
    pr.Parameters.Add(url);
    pr.Options := [];
    try
      pr.Execute;
      Result := True;
    except
      Result := False;
    end;
  finally
    pr.Free;
  end;
end;

end.
