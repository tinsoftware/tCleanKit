{ tCleanKit – kiểm tra thiết lập trình duyệt bị đổi (kiểu "browser hijacker") – CHỈ ĐỌC, không sửa gì.
  Xem: công cụ tìm kiếm mặc định, trang chủ, trang mở khi khởi động (Chrome / Edge / Brave / Cốc Cốc / Vivaldi / Chromium / Opera –
  tệp Preferences / Secure Preferences; Firefox – prefs.js / user.js), chính sách trình duyệt (registry HKLM / HKCU \SOFTWARE\Policies,
  /etc/…/policies), lối tắt trình duyệt có kèm địa chỉ web (Windows), proxy, tệp hosts.
  Không đọc cookie / lịch sử / mật khẩu / dấu trang. Mỗi mục kèm cách sửa CHÍNH THỨC (Cài đặt của trình duyệt › Đặt lại chế độ cài đặt,
  chrome://policy, Cài đặt Windows › Proxy, Notepad quyền quản trị cho hosts…). Lời lẽ trung tính: "khác thường", "nên xem lại".
  Thử nghiệm: biến TCK_HIJACK_ROOT = tiền tố cho /etc/…, /usr/lib/… và tệp hosts (Linux / macOS).
  Không phụ thuộc LCL. }
unit tck_hijack;

{$mode objfpc}{$H+}

interface

type
  THijackSev = (hsInfo, hsReview);          // Info = để biết; Review = khác thường, nên xem lại
  THijackItem = record
    Area: string;      // 'search' | 'homepage' | 'startup' | 'policy' | 'shortcut' | 'proxy' | 'hosts' | 'dns'
    Browser, Profile: string;   // '' khi không riêng trình duyệt nào
    Title, Value, Advice: string;   // Title / Advice đã dịch; Value = địa chỉ / khoá / dòng thật
    Where: string;     // tệp hoặc khoá registry để mở / chỉ ra
    Sev: THijackSev;
  end;
  THijackItems = array of THijackItem;

function HijackScan(Cancel: PBoolean): THijackItems;
function HijackAreaName(const Area: string): string;   // đã dịch

implementation

uses
  Classes, SysUtils, StrUtils, fpjson, jsonparser, tck_sys, tck_i18n
  {$IFDEF WINDOWS}, Windows, Registry, ActiveX, ShlObj{$ENDIF}
  {$IFDEF UNIX}, Unix{$ENDIF};

const
  GOOD_HOSTS: array[0..16] of string = ('google.*', 'bing.com', 'duckduckgo.com', 'search.yahoo.com', 'yandex.*',   {noi18n}
    'coccoc.com', 'ecosia.org', 'search.brave.com', 'startpage.com', 'naver.com', 'baidu.com', 'qwant.com',       {noi18n}
    'perplexity.ai', 'chatgpt.com', 'msn.com', 'microsoft.com', 'yahoo.com');                                    {noi18n}
  // 'search' đã gồm searchfor / safesearch / search- / -search
  HIJACK_WORDS: array[0..2] of string = ('search', 'find', 'mystart');      {noi18n}

type
  TChromium = record
    Name, Win, WinRoaming, Linux, Mac: string;   // Win: dưới %LOCALAPPDATA%; WinRoaming: dưới %APPDATA% (Opera)
  end;

const
  CHROMIUMS: array[0..7] of TChromium = (
    (Name: 'Google Chrome'; Win: 'Google\Chrome\User Data'; WinRoaming: ''; Linux: '.config/google-chrome';           {noi18n}
      Mac: 'Library/Application Support/Google/Chrome'),                                                              {noi18n}
    (Name: 'Microsoft Edge'; Win: 'Microsoft\Edge\User Data'; WinRoaming: ''; Linux: '.config/microsoft-edge';        {noi18n}
      Mac: 'Library/Application Support/Microsoft Edge'),                                                             {noi18n}
    (Name: 'Brave'; Win: 'BraveSoftware\Brave-Browser\User Data'; WinRoaming: '';                                      {noi18n}
      Linux: '.config/BraveSoftware/Brave-Browser'; Mac: 'Library/Application Support/BraveSoftware/Brave-Browser'), {noi18n}
    (Name: 'Cốc Cốc'; Win: 'CocCoc\Browser\User Data'; WinRoaming: ''; Linux: '.config/coccoc';                       {noi18n}
      Mac: 'Library/Application Support/Coccoc'),                                                                     {noi18n}
    (Name: 'Vivaldi'; Win: 'Vivaldi\User Data'; WinRoaming: ''; Linux: '.config/vivaldi';                             {noi18n}
      Mac: 'Library/Application Support/Vivaldi'),                                                                    {noi18n}
    (Name: 'Chromium'; Win: 'Chromium\User Data'; WinRoaming: ''; Linux: '.config/chromium';                          {noi18n}
      Mac: 'Library/Application Support/Chromium'),                                                                   {noi18n}
    (Name: 'Opera'; Win: ''; WinRoaming: 'Opera Software\Opera Stable'; Linux: '.config/opera';                       {noi18n}
      Mac: 'Library/Application Support/com.operasoftware.Opera'),                                                    {noi18n}
    (Name: 'Opera GX'; Win: ''; WinRoaming: 'Opera Software\Opera GX Stable'; Linux: '';                              {noi18n}
      Mac: 'Library/Application Support/com.operasoftware.OperaGX'));                                                {noi18n}

var
  GDomainKnown: Boolean = False;
  GDomain: Boolean = False;

{ ---------- tiện ích ---------- }

procedure Add(var L: THijackItems; const Area, Browser, Profile, Title, Value, Advice, Where: string; Sev: THijackSev);
var
  n: Integer;
begin
  n := Length(L);
  SetLength(L, n + 1);
  L[n].Area := Area;
  L[n].Browser := Browser;
  L[n].Profile := Profile;
  L[n].Title := Title;
  L[n].Value := Value;
  L[n].Advice := Advice;
  L[n].Where := Where;
  L[n].Sev := Sev;
end;

function Cancelled(Cancel: PBoolean): Boolean; inline;
begin
  Result := (Cancel <> nil) and Cancel^;
end;

function HomeDir: string;
begin
  {$IFDEF WINDOWS}
  Result := EnvUtf8('USERPROFILE');   {noi18n}
  {$ELSE}
  Result := EnvUtf8('HOME');          {noi18n}
  {$ENDIF}
  if Result <> '' then
    Result := IncludeTrailingPathDelimiter(Result);
end;

{ tiền tố cho đường dẫn hệ thống (thử nghiệm) }
function SysRoot: string;
begin
  Result := EnvUtf8('TCK_HIJACK_ROOT');   {noi18n}
  if (Result <> '') and (Result[Length(Result)] = PathDelim) then
    SetLength(Result, Length(Result) - 1);
end;

function ReadTextFile(const FN: string; MaxBytes: Int64 = 32 * 1024 * 1024): string;
var
  fs: TFileStream;
  n: Int64;
begin
  Result := '';
  try
    fs := TFileStream.Create(FN, fmOpenRead or fmShareDenyNone);
    try
      n := fs.Size;
      if (n <= 0) or (n > MaxBytes) then
        Exit;
      SetLength(Result, n);
      fs.ReadBuffer(Result[1], n);
    finally
      fs.Free;
    end;
  except
    Result := '';
  end;
end;

function LoadJson(const FN: string): TJSONData;
var
  txt: string;
begin
  Result := nil;
  if not FileExists(FN) then
    Exit;
  txt := ReadTextFile(FN);
  if txt = '' then
    Exit;
  try
    Result := GetJSON(txt);
  except
    FreeAndNil(Result);
  end;
end;

{ tên máy chủ trong URL, chữ thường, bỏ "www." }
function UrlHost(const Url: string): string;
var
  s: string;
  p: Integer;
begin
  s := LowerCase(Trim(Url));
  p := Pos('://', s);
  if p > 0 then
    Delete(s, 1, p + 2);
  p := 1;
  while (p <= Length(s)) and not (s[p] in ['/', '?', '#', '\']) do
    Inc(p);
  s := Copy(s, 1, p - 1);
  p := RPos('@', s);
  if p > 0 then
    Delete(s, 1, p);
  if (s <> '') and (s[1] <> '[') then
  begin
    p := Pos(':', s);
    if p > 0 then
      SetLength(s, p - 1);
  end;
  if AnsiStartsStr('www.', s) then     {noi18n}
    Delete(s, 1, 4);
  Result := s;
end;

{ trang nội bộ của trình duyệt (chrome://, about:, edge://…) hoặc mẫu google:baseURL }
function IsInternalUrl(const Url: string): Boolean;
var
  u: string;
begin
  u := LowerCase(Trim(Url));
  Result := (u = '') or AnsiStartsStr('chrome://', u) or AnsiStartsStr('edge://', u) or AnsiStartsStr('about:', u) or     {noi18n}
    AnsiStartsStr('brave://', u) or AnsiStartsStr('vivaldi://', u) or AnsiStartsStr('opera://', u) or                    {noi18n}
    AnsiStartsStr('coccoc://', u) or AnsiStartsStr('{google:', u) or AnsiStartsStr('file:', u);                         {noi18n}
end;

function GoodHost(const Host: string): Boolean;
var
  labels: TStringArray;
  i, j, k: Integer;
  pat, base: string;
  ok: Boolean;
begin
  Result := False;
  if Host = '' then
    Exit;
  labels := Host.Split(['.']);
  for i := Low(GOOD_HOSTS) to High(GOOD_HOSTS) do
  begin
    pat := GOOD_HOSTS[i];
    if AnsiEndsStr('.*', pat) then     {noi18n}
    begin
      base := Copy(pat, 1, Length(pat) - 2);
      // base là một nhãn, sau nó chỉ còn đuôi tên miền ngắn: google.com, google.com.vn, google.co.uk
      for j := 0 to High(labels) - 1 do
        if labels[j] = base then
        begin
          ok := True;
          for k := j + 1 to High(labels) do
            if (Length(labels[k]) < 2) or (Length(labels[k]) > 3) then
              ok := False;
          if ok then
            Exit(True);
        end;
    end
    else if (Host = pat) or AnsiEndsStr('.' + pat, Host) then
      Exit(True);
  end;
end;

{ địa chỉ trang chủ / trang khởi động có dấu hiệu thường gặp của phần mềm đổi trang – thận trọng: chỉ khi tên miền lạ }
function SuspiciousUrl(const Url: string): Boolean;
var
  h, u: string;
  i: Integer;
begin
  Result := False;
  if IsInternalUrl(Url) then
    Exit;
  u := LowerCase(Url);
  if AnsiStartsStr('chrome-extension://', u) or AnsiStartsStr('moz-extension://', u) then   {noi18n}
    Exit(True);   // trang chủ là trang của một extension
  h := UrlHost(Url);
  if (h = '') or GoodHost(h) then
    Exit;
  for i := Low(HIJACK_WORDS) to High(HIJACK_WORDS) do
    if Pos(HIJACK_WORDS[i], h) > 0 then
      Exit(True);
  if (Pos('{searchterms}', u) > 0) or (Pos('?q=', u) > 0) or (Pos('&q=', u) > 0) then   {noi18n}
    Exit(True);
end;

function UrlSev(const Url: string): THijackSev;
begin
  if SuspiciousUrl(Url) then
    Result := hsReview
  else
    Result := hsInfo;
end;

{ ---------- máy thuộc tên miền (domain) của tổ chức ---------- }

{$IFDEF WINDOWS}
function TckGetComputerNameExW(NameType: Integer; lpBuffer: PWideChar; nSize: PDWORD): BOOL; stdcall;
  external 'kernel32.dll' name 'GetComputerNameExW';
{$ENDIF}

function DomainJoined: Boolean;
{$IFDEF WINDOWS}
var
  buf: array[0..255] of WideChar;
  n: DWORD;
{$ENDIF}
begin
  if GDomainKnown then
    Exit(GDomain);
  GDomain := False;
  {$IFDEF WINDOWS}
  n := Length(buf);
  FillChar(buf, SizeOf(buf), 0);
  if TckGetComputerNameExW(2 {ComputerNameDnsDomain}, @buf[0], @n) and (n > 0) then
    GDomain := Trim(UTF8Encode(UnicodeString(PWideChar(@buf[0])))) <> '';
  if not GDomain then
    GDomain := EnvUtf8('USERDNSDOMAIN') <> '';   {noi18n}
  {$ENDIF}
  GDomainKnown := True;
  Result := GDomain;
end;

{ ---------- Chromium ---------- }

function FindPathIn(D1, D2: TJSONData; const Path: string): TJSONData;
begin
  Result := nil;
  if D1 <> nil then
    Result := D1.FindPath(Path);
  if (Result = nil) and (D2 <> nil) then
    Result := D2.FindPath(Path);
end;

function JStr(D: TJSONData): string;
begin
  if (D <> nil) and (D.JSONType = jtString) then
    Result := D.AsString
  else
    Result := '';
end;

procedure ScanChromiumProfile(var L: THijackItems; const Browser, Dir, Profile: string);
var
  pref, sec, d: TJSONData;
  url, nm, kw, h, wh: string;
  ntp: Boolean;
  i: Integer;
begin
  pref := LoadJson(Dir + 'Preferences');          {noi18n}
  sec := LoadJson(Dir + 'Secure Preferences');    {noi18n}
  try
    if (pref = nil) and (sec = nil) then
      Exit;
    wh := Dir + 'Preferences';   {noi18n}
    // công cụ tìm kiếm mặc định – không có = mặc định của trình duyệt → không báo
    url := JStr(FindPathIn(sec, pref, 'default_search_provider_data.template_url_data.url'));          {noi18n}
    if url <> '' then
    begin
      nm := JStr(FindPathIn(sec, pref, 'default_search_provider_data.template_url_data.short_name'));  {noi18n}
      kw := JStr(FindPathIn(sec, pref, 'default_search_provider_data.template_url_data.keyword'));     {noi18n}
      h := UrlHost(url);
      if IsInternalUrl(url) or GoodHost(h) then
        Add(L, 'search', Browser, Profile, _('Công cụ tìm kiếm mặc định') + IfThen(nm <> '', ': ' + nm),   {noi18n}
          url, _('Là công cụ tìm kiếm quen thuộc. Đổi ở Cài đặt của trình duyệt › Công cụ tìm kiếm.'), wh, hsInfo)
      else
        Add(L, 'search', Browser, Profile, _('Công cụ tìm kiếm mặc định khác thường') +   {noi18n}
          IfThen(nm <> '', ': ' + nm) + IfThen((kw <> '') and (kw <> nm), ' (' + kw + ')'), url,
          _('Nếu không phải bạn chọn: mở Cài đặt của trình duyệt › Công cụ tìm kiếm để chọn lại, hoặc Cài đặt › Đặt lại chế độ cài đặt (Reset settings).'), wh, hsReview);
    end;
    // trang chủ – chỉ khi không dùng trang Thẻ mới
    url := JStr(FindPathIn(sec, pref, 'homepage'));   {noi18n}
    d := FindPathIn(sec, pref, 'homepage_is_newtabpage');   {noi18n}
    ntp := (d <> nil) and (d.JSONType = jtBoolean) and d.AsBoolean;
    if (url <> '') and not ntp and not IsInternalUrl(url) then
      Add(L, 'homepage', Browser, Profile, _('Trang chủ'), url,   {noi18n}
        IfThen(UrlSev(url) = hsReview,
          _('Địa chỉ khác thường – nếu không phải bạn đặt: Cài đặt › Giao diện › Nút Trang chủ để sửa, hoặc Cài đặt › Đặt lại chế độ cài đặt.'),
          _('Đổi ở Cài đặt của trình duyệt › Giao diện › Nút Trang chủ.')), wh, UrlSev(url));
    // trang mở khi khởi động: restore_on_startup = 4 → mở các trang cụ thể
    d := FindPathIn(sec, pref, 'session.restore_on_startup');   {noi18n}
    if (d <> nil) and (d.JSONType = jtNumber) and (d.AsInteger = 4) then
    begin
      d := FindPathIn(sec, pref, 'session.startup_urls');   {noi18n}
      if (d <> nil) and (d.JSONType = jtArray) then
        for i := 0 to d.Count - 1 do
        begin
          url := JStr(d.Items[i]);
          if (url = '') or IsInternalUrl(url) then
            Continue;
          Add(L, 'startup', Browser, Profile, _('Trang mở khi khởi động'), url,   {noi18n}
            IfThen(UrlSev(url) = hsReview,
              _('Địa chỉ khác thường – nếu không phải bạn đặt: Cài đặt › Khi khởi động để xoá trang này, hoặc Cài đặt › Đặt lại chế độ cài đặt.'),
              _('Đổi ở Cài đặt của trình duyệt › Khi khởi động.')), wh, UrlSev(url));
        end;
    end;
  finally
    pref.Free;
    sec.Free;
  end;
end;

procedure ScanChromiumDir(var L: THijackItems; const Browser, Root: string; Cancel: PBoolean);
var
  sr: TSearchRec;
  r: string;
begin
  r := IncludeTrailingPathDelimiter(Root);
  if not DirectoryExists(r) then
    Exit;
  // Opera: thư mục dữ liệu chính là hồ sơ
  if FileExists(r + 'Preferences') then   {noi18n}
    ScanChromiumProfile(L, Browser, r, '');
  if FindFirst(r + '*', faDirectory, sr) = 0 then
  try
    repeat
      if Cancelled(Cancel) then
        Break;
      if ((sr.Attr and faDirectory) = 0) or (sr.Name = '.') or (sr.Name = '..') then
        Continue;
      if (sr.Name = 'Default') or AnsiStartsStr('Profile ', sr.Name) then   {noi18n}
        if FileExists(r + sr.Name + PathDelim + 'Preferences') then   {noi18n}
          ScanChromiumProfile(L, Browser, r + sr.Name + PathDelim, sr.Name);
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
end;

procedure ScanChromium(var L: THijackItems; Cancel: PBoolean);
var
  i: Integer;
  root: string;
begin
  for i := Low(CHROMIUMS) to High(CHROMIUMS) do
  begin
    if Cancelled(Cancel) then
      Exit;
    root := '';
    {$IFDEF WINDOWS}
    if CHROMIUMS[i].Win <> '' then
      root := IncludeTrailingPathDelimiter(EnvUtf8('LOCALAPPDATA')) + CHROMIUMS[i].Win   {noi18n}
    else if CHROMIUMS[i].WinRoaming <> '' then
      root := IncludeTrailingPathDelimiter(EnvUtf8('APPDATA')) + CHROMIUMS[i].WinRoaming;   {noi18n}
    {$ELSE}
    {$IFDEF DARWIN}
    if CHROMIUMS[i].Mac <> '' then
      root := HomeDir + CHROMIUMS[i].Mac;
    {$ELSE}
    if CHROMIUMS[i].Linux <> '' then
      root := HomeDir + CHROMIUMS[i].Linux;
    {$ENDIF}
    {$ENDIF}
    if (root <> '') and (HomeDir <> '') then
      ScanChromiumDir(L, CHROMIUMS[i].Name, root, Cancel);
  end;
end;

{ ---------- Firefox ---------- }

{ user_pref("tên", giá trị); → Name, Value (bỏ nháy) }
function ParsePrefLine(const Line: string; out Name, Value: string): Boolean;
var
  s: string;
  p, q: Integer;
begin
  Result := False;
  s := Trim(Line);
  if not (AnsiStartsStr('user_pref(', s) or AnsiStartsStr('pref(', s)) then   {noi18n}
    Exit;
  p := Pos('"', s);
  if p = 0 then
    Exit;
  q := PosEx('"', s, p + 1);
  if q = 0 then
    Exit;
  Name := Copy(s, p + 1, q - p - 1);
  s := Trim(Copy(s, q + 1, MaxInt));
  if (s = '') or (s[1] <> ',') then
    Exit;
  s := Trim(Copy(s, 2, MaxInt));
  if AnsiEndsStr(';', s) then
    s := Trim(Copy(s, 1, Length(s) - 1));
  if AnsiEndsStr(')', s) then
    s := Trim(Copy(s, 1, Length(s) - 1));
  if (Length(s) >= 2) and (s[1] = '"') and (s[Length(s)] = '"') then
    s := StringReplace(StringReplace(Copy(s, 2, Length(s) - 2), '\"', '"', [rfReplaceAll]), '\\', '\', [rfReplaceAll]);
  Value := s;
  Result := True;
end;

procedure ScanFirefoxPrefs(var L: THijackItems; const FN, Profile: string; IsUserJs: Boolean);
var
  sl: TStringList;
  i, j: Integer;
  nm, v: string;
  urls: TStringArray;
  sev: THijackSev;
  adv: string;
begin
  if not FileExists(FN) then
    Exit;
  sl := TStringList.Create;
  try
    try
      sl.Text := ReadTextFile(FN);
    except
      Exit;
    end;
    for i := 0 to sl.Count - 1 do
    begin
      if not ParsePrefLine(sl[i], nm, v) then
        Continue;
      if nm = 'browser.startup.homepage' then   {noi18n}
      begin
        urls := v.Split(['|']);
        for j := 0 to High(urls) do
        begin
          if IsInternalUrl(urls[j]) then
            Continue;
          if IsUserJs then
          begin
            sev := hsReview;
            adv := _('Tệp user.js đặt lại trang chủ mỗi lần Firefox mở – nếu không phải bạn tạo: đóng Firefox, xoá dòng này (hoặc cả tệp) bằng trình soạn thảo, hoặc dùng Làm mới Firefox.');
          end
          else
          begin
            sev := UrlSev(urls[j]);
            if sev = hsReview then
              adv := _('Địa chỉ khác thường – nếu không phải bạn đặt: mở Cài đặt (about:preferences) › Trang chủ để sửa, hoặc Trợ giúp › Thông tin khắc phục sự cố › Làm mới Firefox.')
            else
              adv := _('Đổi ở Cài đặt của Firefox (about:preferences) › Trang chủ.');
          end;
          Add(L, 'homepage', 'Firefox', Profile, IfThen(IsUserJs, _('Trang chủ đặt trong user.js'), _('Trang chủ')),   {noi18n}
            urls[j], adv, FN, sev);
        end;
      end
      else if nm = 'keyword.URL' then   {noi18n}
      begin
        if (v <> '') and not GoodHost(UrlHost(v)) then
          Add(L, 'search', 'Firefox', Profile, _('Tìm kiếm từ thanh địa chỉ khác thường'), v,   {noi18n}
            _('Nếu không phải bạn đặt: gõ about:config, tìm keyword.URL và bấm Đặt lại, hoặc dùng Làm mới Firefox.'),
            FN, hsReview);
      end
      else if (nm = 'browser.search.defaultenginename') and IsUserJs then   {noi18n}
        Add(L, 'search', 'Firefox', Profile, _('Công cụ tìm kiếm đặt trong user.js'), v,   {noi18n}
          _('Tệp user.js đặt công cụ tìm kiếm mỗi lần Firefox mở – nếu không phải bạn tạo: đóng Firefox, xoá dòng này bằng trình soạn thảo, rồi chọn lại ở Cài đặt › Tìm kiếm.'), FN, hsReview);
    end;
  finally
    sl.Free;
  end;
end;

procedure ScanFirefox(var L: THijackItems; Cancel: PBoolean);
var
  base, ini, pth, prof: string;
  sl: TStringList;
  i: Integer;
  rel: Boolean;
  bases: array of string;
  b: Integer;

  procedure Flush;
  var
    d: string;
  begin
    if pth = '' then
      Exit;
    pth := StringReplace(pth, '/', PathDelim, [rfReplaceAll]);
    if rel then
      d := base + pth
    else
      d := pth;
    d := IncludeTrailingPathDelimiter(d);
    prof := ExtractFileName(ExcludeTrailingPathDelimiter(d));
    ScanFirefoxPrefs(L, d + 'prefs.js', prof, False);   {noi18n}
    ScanFirefoxPrefs(L, d + 'user.js', prof, True);     {noi18n}
    pth := '';
    rel := True;
  end;

begin
  {$IFDEF WINDOWS}
  bases := [IncludeTrailingPathDelimiter(EnvUtf8('APPDATA')) + 'Mozilla\Firefox\'];   {noi18n}
  {$ELSE}
  {$IFDEF DARWIN}
  bases := [HomeDir + 'Library/Application Support/Firefox/'];   {noi18n}
  {$ELSE}
  bases := [HomeDir + '.mozilla/firefox/', HomeDir + 'snap/firefox/common/.mozilla/firefox/'];   {noi18n}
  {$ENDIF}
  {$ENDIF}
  if HomeDir = '' then
    Exit;
  for b := 0 to High(bases) do
  begin
    if Cancelled(Cancel) then
      Exit;
    base := bases[b];
    ini := base + 'profiles.ini';   {noi18n}
    if not FileExists(ini) then
      Continue;
    sl := TStringList.Create;
    try
      sl.Text := ReadTextFile(ini);
      pth := '';
      rel := True;
      for i := 0 to sl.Count - 1 do
      begin
        if AnsiStartsStr('[', Trim(sl[i])) then
          Flush
        else if AnsiStartsText('Path=', Trim(sl[i])) then   {noi18n}
          pth := Copy(Trim(sl[i]), 6, MaxInt)
        else if AnsiStartsText('IsRelative=', Trim(sl[i])) then   {noi18n}
          rel := Trim(Copy(Trim(sl[i]), 12, MaxInt)) <> '0';
      end;
      Flush;
    finally
      sl.Free;
    end;
  end;
end;

{ ---------- chính sách trình duyệt ---------- }

function PolicyAdvice(FromFile: Boolean): string;
begin
  if DomainJoined then
    Result := _('Do tổ chức (cơ quan, trường học) quản lý – hỏi quản trị viên nếu cần đổi.')
  else if FromFile then
    Result := _('Máy cá nhân thường không có chính sách trình duyệt – xem chrome://policy (Firefox: about:policies); nếu không phải bạn đặt, xoá tệp này với quyền root.')
  else
    Result := _('Máy cá nhân thường không có chính sách trình duyệt – xem chrome://policy (edge://policy); nếu không phải do tổ chức đặt, dùng Microsoft Defender quét ngoại tuyến rồi xoá khoá bằng regedit.');
end;

function PolicySev: THijackSev;
begin
  if DomainJoined then
    Result := hsInfo
  else
    Result := hsReview;
end;

function PolicyTitle(const Key: string): string;
begin
  if (Key = 'HomepageLocation') or (Key = 'Homepage') then   {noi18n}
    Result := _('Chính sách đặt trang chủ')
  else if Key = 'RestoreOnStartupURLs' then   {noi18n}
    Result := _('Chính sách đặt trang mở khi khởi động')
  else if Key = 'NewTabPageLocation' then   {noi18n}
    Result := _('Chính sách đặt trang Thẻ mới')
  else if AnsiStartsStr('DefaultSearchProvider', Key) or (Key = 'SearchEngines') then   {noi18n}
    Result := _('Chính sách đặt công cụ tìm kiếm')
  else if AnsiStartsStr('Proxy', Key) then   {noi18n}
    Result := _('Chính sách đặt proxy')
  else if (Key = 'ExtensionInstallForcelist') or (Key = 'Extensions') or (Key = 'ExtensionSettings') then   {noi18n}
    Result := _('Chính sách bắt buộc cài extension')
  else
    Result := _('Chính sách trình duyệt');
end;

const
  CHROMIUM_POLICY_KEYS: array[0..9] of string = ('HomepageLocation', 'RestoreOnStartupURLs', 'NewTabPageLocation',   {noi18n}
    'DefaultSearchProviderEnabled', 'DefaultSearchProviderSearchURL', 'DefaultSearchProviderName', 'ProxyMode',       {noi18n}
    'ProxyServer', 'ProxyPacUrl', 'ExtensionInstallForcelist');                                                       {noi18n}

function JsonShort(D: TJSONData): string;
begin
  case D.JSONType of
    jtString: Result := D.AsString;
    jtNumber, jtBoolean: Result := D.AsJSON;
  else
    Result := D.AsJSON;
  end;
  if Length(Result) > 300 then
    Result := Copy(Result, 1, 300) + '…';
end;

procedure PolicyFromChromiumJson(var L: THijackItems; const Browser, FN: string);
var
  j, d: TJSONData;
  i: Integer;
  v: string;
begin
  j := LoadJson(FN);
  if j = nil then
    Exit;
  try
    if j.JSONType <> jtObject then
      Exit;
    for i := Low(CHROMIUM_POLICY_KEYS) to High(CHROMIUM_POLICY_KEYS) do
    begin
      d := TJSONObject(j).Find(CHROMIUM_POLICY_KEYS[i]);
      if d = nil then
        Continue;
      if (CHROMIUM_POLICY_KEYS[i] = 'ExtensionInstallForcelist') and (d.JSONType = jtArray) then   {noi18n}
        v := Format(_('%d extension'), [d.Count])
      else
        v := JsonShort(d);
      Add(L, 'policy', Browser, '', PolicyTitle(CHROMIUM_POLICY_KEYS[i]), CHROMIUM_POLICY_KEYS[i] + ' = ' + v,   {noi18n}
        PolicyAdvice(True), FN, PolicySev);
    end;
  finally
    j.Free;
  end;
end;

procedure PolicyFromFirefoxJson(var L: THijackItems; const FN: string);
var
  j, p, d: TJSONData;
  v: string;
  n, i: Integer;
begin
  j := LoadJson(FN);
  if j = nil then
    Exit;
  try
    p := j.FindPath('policies');   {noi18n}
    if (p = nil) or (p.JSONType <> jtObject) then
      Exit;
    d := p.FindPath('Homepage.URL');   {noi18n}
    if d <> nil then
      Add(L, 'policy', 'Firefox', '', PolicyTitle('Homepage'), 'Homepage.URL = ' + JsonShort(d), PolicyAdvice(True), FN,   {noi18n}
        PolicySev);
    d := p.FindPath('SearchEngines.Default');   {noi18n}
    if d <> nil then
      Add(L, 'policy', 'Firefox', '', PolicyTitle('SearchEngines'), 'SearchEngines.Default = ' + JsonShort(d),   {noi18n}
        PolicyAdvice(True), FN, PolicySev);
    d := p.FindPath('Proxy');   {noi18n}
    if d <> nil then
      Add(L, 'policy', 'Firefox', '', PolicyTitle('Proxy'), 'Proxy = ' + JsonShort(d), PolicyAdvice(True), FN, PolicySev);   {noi18n}
    n := 0;
    d := p.FindPath('Extensions.Install');   {noi18n}
    if (d <> nil) and (d.JSONType = jtArray) then
      n := d.Count;
    d := p.FindPath('ExtensionSettings');   {noi18n}
    if (d <> nil) and (d.JSONType = jtObject) then
      for i := 0 to d.Count - 1 do
        if (d.Items[i].JSONType = jtObject) and
          (JStr(d.Items[i].FindPath('installation_mode')) = 'force_installed') then   {noi18n}
          Inc(n);
    if n > 0 then
    begin
      v := Format(_('%d extension'), [n]);
      Add(L, 'policy', 'Firefox', '', PolicyTitle('Extensions'), 'Extensions = ' + v, PolicyAdvice(True), FN, PolicySev);   {noi18n}
    end;
  finally
    j.Free;
  end;
end;

{$IFDEF WINDOWS}
function RegValText(r: TRegistry; const Nm: string): string;
var
  info: TRegDataInfo;
begin
  Result := '';
  try
    if not r.GetDataInfo(Nm, info) then
      Exit;
    case info.RegData of
      rdString, rdExpandString: Result := r.ReadString(Nm);
      rdInteger: Result := IntToStr(r.ReadInteger(Nm));
    else
      Result := '(…)';
    end;
  except
    Result := '';
  end;
end;

procedure PolicyFromRegistry(var L: THijackItems; Root: HKEY; const RootName, Browser, Key: string; IsFirefox: Boolean);
var
  r: TRegistry;
  i, n: Integer;
  names: TStringList;
  where, v: string;

  function CountValues(const Sub: string): Integer;
  var
    r2: TRegistry;
    nm: TStringList;
  begin
    Result := -1;
    r2 := TRegistry.Create(KEY_READ);
    nm := TStringList.Create;
    try
      r2.RootKey := Root;
      if r2.OpenKeyReadOnly(Key + '\' + Sub) then
      begin
        r2.GetValueNames(nm);
        Result := nm.Count;
      end;
    finally
      nm.Free;
      r2.Free;
    end;
  end;

  function SubValue(const Sub, Nm: string): string;
  var
    r2: TRegistry;
  begin
    Result := '';
    r2 := TRegistry.Create(KEY_READ);
    try
      r2.RootKey := Root;
      if r2.OpenKeyReadOnly(Key + '\' + Sub) then
        Result := RegValText(r2, Nm);
    finally
      r2.Free;
    end;
  end;

begin
  where := RootName + '\' + Key;
  r := TRegistry.Create(KEY_READ);
  names := TStringList.Create;
  try
    r.RootKey := Root;
    if not r.OpenKeyReadOnly(Key) then
      Exit;
    if IsFirefox then
    begin
      v := SubValue('Homepage', 'URL');   {noi18n}
      if v <> '' then
        Add(L, 'policy', Browser, '', PolicyTitle('Homepage'), 'Homepage\URL = ' + v, PolicyAdvice(False), where, PolicySev);   {noi18n}
      v := SubValue('SearchEngines', 'Default');   {noi18n}
      if v <> '' then
        Add(L, 'policy', Browser, '', PolicyTitle('SearchEngines'), 'SearchEngines\Default = ' + v, PolicyAdvice(False),   {noi18n}
          where, PolicySev);
      v := SubValue('Proxy', 'Mode');   {noi18n}
      if v <> '' then
        Add(L, 'policy', Browser, '', PolicyTitle('Proxy'), 'Proxy\Mode = ' + v, PolicyAdvice(False), where, PolicySev);   {noi18n}
      n := CountValues('Extensions\Install');   {noi18n}
      if n > 0 then
        Add(L, 'policy', Browser, '', PolicyTitle('Extensions'), 'Extensions\Install = ' + Format(_('%d extension'), [n]),   {noi18n}
          PolicyAdvice(False), where, PolicySev);
      Exit;
    end;
    r.GetValueNames(names);
    for i := Low(CHROMIUM_POLICY_KEYS) to High(CHROMIUM_POLICY_KEYS) do
    begin
      if (CHROMIUM_POLICY_KEYS[i] = 'RestoreOnStartupURLs') or (CHROMIUM_POLICY_KEYS[i] = 'ExtensionInstallForcelist') then   {noi18n}
      begin
        // danh sách là khoá con với các giá trị 1, 2, 3…
        n := CountValues(CHROMIUM_POLICY_KEYS[i]);
        if n > 0 then
        begin
          if CHROMIUM_POLICY_KEYS[i] = 'RestoreOnStartupURLs' then   {noi18n}
            v := SubValue(CHROMIUM_POLICY_KEYS[i], '1') + IfThen(n > 1, Format(' (+%d)', [n - 1]))   {noi18n}
          else
            v := Format(_('%d extension'), [n]);
          Add(L, 'policy', Browser, '', PolicyTitle(CHROMIUM_POLICY_KEYS[i]), CHROMIUM_POLICY_KEYS[i] + ' = ' + v,   {noi18n}
            PolicyAdvice(False), where + '\' + CHROMIUM_POLICY_KEYS[i], PolicySev);
        end;
        Continue;
      end;
      if names.IndexOf(CHROMIUM_POLICY_KEYS[i]) < 0 then
        Continue;
      v := RegValText(r, CHROMIUM_POLICY_KEYS[i]);
      Add(L, 'policy', Browser, '', PolicyTitle(CHROMIUM_POLICY_KEYS[i]), CHROMIUM_POLICY_KEYS[i] + ' = ' + v,   {noi18n}
        PolicyAdvice(False), where, PolicySev);
    end;
  finally
    names.Free;
    r.Free;
  end;
end;
{$ENDIF}

procedure ScanPolicies(var L: THijackItems; Cancel: PBoolean);
{$IFDEF WINDOWS}
const
  KEYS: array[0..4] of record Browser, Key: string; Ff: Boolean; end = (
    (Browser: 'Google Chrome'; Key: 'SOFTWARE\Policies\Google\Chrome'; Ff: False),            {noi18n}
    (Browser: 'Microsoft Edge'; Key: 'SOFTWARE\Policies\Microsoft\Edge'; Ff: False),          {noi18n}
    (Browser: 'Brave'; Key: 'SOFTWARE\Policies\BraveSoftware\Brave'; Ff: False),              {noi18n}
    (Browser: 'Chromium'; Key: 'SOFTWARE\Policies\Chromium'; Ff: False),                      {noi18n}
    (Browser: 'Firefox'; Key: 'SOFTWARE\Policies\Mozilla\Firefox'; Ff: True));                {noi18n}
var
  i: Integer;
begin
  for i := Low(KEYS) to High(KEYS) do
  begin
    if Cancelled(Cancel) then
      Exit;
    PolicyFromRegistry(L, HKEY_LOCAL_MACHINE, 'HKLM', KEYS[i].Browser, KEYS[i].Key, KEYS[i].Ff);   {noi18n}
    PolicyFromRegistry(L, HKEY_CURRENT_USER, 'HKCU', KEYS[i].Browser, KEYS[i].Key, KEYS[i].Ff);    {noi18n}
  end;
end;
{$ELSE}
const
  DIRS: array[0..4] of record Browser, Dir: string; end = (
    (Browser: 'Google Chrome'; Dir: '/etc/opt/chrome/policies/managed'),   {noi18n}
    (Browser: 'Chromium'; Dir: '/etc/chromium/policies/managed'),          {noi18n}
    (Browser: 'Chromium'; Dir: '/etc/chromium-browser/policies/managed'),  {noi18n}
    (Browser: 'Microsoft Edge'; Dir: '/etc/opt/edge/policies/managed'),    {noi18n}
    (Browser: 'Brave'; Dir: '/etc/brave/policies/managed'));               {noi18n}
  FF: array[0..4] of string = ('/usr/lib/firefox/distribution/policies.json',   {noi18n}
    '/usr/lib64/firefox/distribution/policies.json', '/usr/lib/firefox-esr/distribution/policies.json',   {noi18n}
    '/etc/firefox/policies/policies.json',   {noi18n}
    '/Applications/Firefox.app/Contents/Resources/distribution/policies.json');   {noi18n}
var
  i: Integer;
  sr: TSearchRec;
  d: string;
begin
  for i := Low(DIRS) to High(DIRS) do
  begin
    if Cancelled(Cancel) then
      Exit;
    d := SysRoot + DIRS[i].Dir + '/';
    if not DirectoryExists(d) then
      Continue;
    if FindFirst(d + '*.json', faAnyFile, sr) = 0 then
    try
      repeat
        if (sr.Attr and faDirectory) = 0 then
          PolicyFromChromiumJson(L, DIRS[i].Browser, d + sr.Name);
      until FindNext(sr) <> 0;
    finally
      SysUtils.FindClose(sr);
    end;
  end;
  for i := Low(FF) to High(FF) do
    if FileExists(SysRoot + FF[i]) then
      PolicyFromFirefoxJson(L, SysRoot + FF[i]);
end;
{$ENDIF}

{ ---------- lối tắt (Windows) ---------- }

{$IFDEF WINDOWS}
const
  BROWSER_EXES: array[0..10] of record Exe, Name: string; end = (
    (Exe: 'chrome.exe'; Name: 'Google Chrome'), (Exe: 'chrome_proxy.exe'; Name: 'Google Chrome'),   {noi18n}
    (Exe: 'msedge.exe'; Name: 'Microsoft Edge'), (Exe: 'msedge_proxy.exe'; Name: 'Microsoft Edge'),   {noi18n}
    (Exe: 'brave.exe'; Name: 'Brave'), (Exe: 'browser.exe'; Name: 'Cốc Cốc'),                         {noi18n}
    (Exe: 'firefox.exe'; Name: 'Firefox'), (Exe: 'opera.exe'; Name: 'Opera'),                         {noi18n}
    (Exe: 'launcher.exe'; Name: 'Opera'), (Exe: 'vivaldi.exe'; Name: 'Vivaldi'),                      {noi18n}
    (Exe: 'iexplore.exe'; Name: 'Internet Explorer'));                                                {noi18n}
  // tên lối tắt (không .lnk, chữ thường) → đúng là lối tắt của một trình duyệt
  BROWSER_LNK_NAMES: array[0..11] of string = ('google chrome', 'chrome', 'microsoft edge', 'brave', 'cốc cốc',   {noi18n}
    'coccoc', 'firefox', 'mozilla firefox', 'opera', 'opera browser', 'vivaldi', 'chromium');                    {noi18n}

function BrowserOfExe(const Target: string): string;
var
  i: Integer;
  e: string;
begin
  Result := '';
  e := LowerCase(ExtractFileName(Target));
  for i := Low(BROWSER_EXES) to High(BROWSER_EXES) do
    if e = BROWSER_EXES[i].Exe then
    begin
      // browser.exe / launcher.exe là tên chung – chỉ nhận khi nằm trong thư mục của trình duyệt đó
      if (e = 'browser.exe') and (Pos('coccoc', LowerCase(Target)) = 0) then   {noi18n}
        Continue;
      if (e = 'launcher.exe') and (Pos('opera', LowerCase(Target)) = 0) then   {noi18n}
        Continue;
      Exit(BROWSER_EXES[i].Name);
    end;
end;

function ReadLnk(const FN: string; out Target, Args: string): Boolean;
var
  unk: IUnknown;
  sl: IShellLinkW;
  pf: IPersistFile;
  buf: array[0..4095] of WideChar;
begin
  Result := False;
  Target := '';
  Args := '';
  try
    if CoCreateInstance(CLSID_ShellLink, nil, CLSCTX_INPROC_SERVER, IShellLinkW, unk) <> S_OK then
      Exit;
    sl := unk as IShellLinkW;
    pf := unk as IPersistFile;
    if pf.Load(PWideChar(UnicodeString(UTF8Decode(FN))), STGM_READ) <> S_OK then
      Exit;
    FillChar(buf, SizeOf(buf), 0);
    if sl.GetPath(@buf[0], Length(buf), nil, 0) = S_OK then
      Target := UTF8Encode(UnicodeString(PWideChar(@buf[0])));
    FillChar(buf, SizeOf(buf), 0);
    if sl.GetArguments(@buf[0], Length(buf)) = S_OK then
      Args := UTF8Encode(UnicodeString(PWideChar(@buf[0])));
    Result := True;
  except
    Result := False;
  end;
end;

function ArgsHaveUrl(const Args: string): Boolean;
var
  a: string;
begin
  a := LowerCase(Args);
  Result := (Pos('http:', a) > 0) or (Pos('https:', a) > 0) or (Pos('www.', a) > 0) or (Pos('.com', a) > 0);   {noi18n}
end;

procedure CheckLnk(var L: THijackItems; const FN: string);
var
  target, args, br, nm, la: string;
  i: Integer;
  named: Boolean;
begin
  if not ReadLnk(FN, target, args) then
    Exit;
  if target = '' then
    Exit;
  br := BrowserOfExe(target);
  if br <> '' then
  begin
    la := LowerCase(args);
    if Pos('--app-id=', la) > 0 then   {noi18n}
      Exit;   // ứng dụng web cài từ trình duyệt (PWA)
    if ArgsHaveUrl(args) then
    begin
      if Pos('--app=', la) > 0 then   {noi18n}
        Add(L, 'shortcut', br, '', _('Lối tắt mở một trang web dạng ứng dụng'), args,   {noi18n}
          _('Thường do bạn tạo (Tạo lối tắt… › Mở dưới dạng cửa sổ). Nếu không phải, xoá lối tắt rồi tạo lại.'), FN, hsInfo)
      else
        Add(L, 'shortcut', br, '', _('Lối tắt trình duyệt mở kèm một trang web'), args,   {noi18n}
          _('Mở Thuộc tính lối tắt, xoá đoạn địa chỉ sau tên chương trình, hoặc xoá lối tắt rồi tạo lại.'), FN, hsReview);
    end;
    Exit;
  end;
  nm := LowerCase(ChangeFileExt(ExtractFileName(FN), ''));
  named := False;
  for i := Low(BROWSER_LNK_NAMES) to High(BROWSER_LNK_NAMES) do
    if nm = BROWSER_LNK_NAMES[i] then
      named := True;
  if named and SameText(ExtractFileExt(target), '.exe') then   {noi18n}
    Add(L, 'shortcut', '', '', _('Lối tắt mang tên trình duyệt nhưng mở chương trình khác'), target,   {noi18n}
      _('Mở Thuộc tính lối tắt để xem; nếu không phải bạn tạo, xoá lối tắt rồi ghim lại trình duyệt từ menu Start.'), FN,
      hsReview);
end;

procedure ScanLnkDir(var L: THijackItems; const Dir: string; Depth: Integer; Cancel: PBoolean);
var
  sr: TSearchRec;
  d: string;
begin
  if Dir = '' then
    Exit;
  d := IncludeTrailingPathDelimiter(Dir);
  if not DirectoryExists(d) then
    Exit;
  if FindFirst(d + '*', faAnyFile, sr) = 0 then
  try
    repeat
      if Cancelled(Cancel) then
        Break;
      if (sr.Name = '.') or (sr.Name = '..') then
        Continue;
      if (sr.Attr and faDirectory) <> 0 then
      begin
        if Depth > 0 then
          ScanLnkDir(L, d + sr.Name, Depth - 1, Cancel);
      end
      else if SameText(ExtractFileExt(sr.Name), '.lnk') then   {noi18n}
        CheckLnk(L, d + sr.Name);
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
end;

function SpecialDir(Csidl: Integer): string;
var
  buf: array[0..MAX_PATH] of WideChar;
begin
  Result := '';
  FillChar(buf, SizeOf(buf), 0);
  if SHGetSpecialFolderPathW(0, @buf[0], Csidl, False) then
    Result := UTF8Encode(UnicodeString(PWideChar(@buf[0])));
end;

procedure ScanShortcuts(var L: THijackItems; Cancel: PBoolean);
var
  hr: HRESULT;
begin
  hr := CoInitializeEx(nil, COINIT_APARTMENTTHREADED);
  try
    ScanLnkDir(L, SpecialDir(CSIDL_DESKTOPDIRECTORY), 0, Cancel);
    ScanLnkDir(L, SpecialDir(CSIDL_COMMON_DESKTOPDIRECTORY), 0, Cancel);
    ScanLnkDir(L, SpecialDir(CSIDL_PROGRAMS), 2, Cancel);
    ScanLnkDir(L, SpecialDir(CSIDL_COMMON_PROGRAMS), 2, Cancel);
    ScanLnkDir(L, IncludeTrailingPathDelimiter(EnvUtf8('APPDATA')) +   {noi18n}
      'Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar', 0, Cancel);   {noi18n}
  finally
    // S_OK / S_FALSE: lần gọi này đã khởi tạo (hoặc tăng đếm) → trả lại; RPC_E_CHANGED_MODE: luồng đã khởi tạo kiểu khác
    if (hr = S_OK) or (hr = S_FALSE) then
      CoUninitialize;
  end;
end;
{$ENDIF}

{ ---------- proxy ---------- }

procedure ScanProxy(var L: THijackItems);
{$IFDEF WINDOWS}
const
  IS_KEY = 'Software\Microsoft\Windows\CurrentVersion\Internet Settings';   {noi18n}
var
  r: TRegistry;
  srv, pac: string;
  en: Boolean;
  sev: THijackSev;
  adv: string;
begin
  r := TRegistry.Create(KEY_READ);
  try
    r.RootKey := HKEY_CURRENT_USER;
    if not r.OpenKeyReadOnly(IS_KEY) then
      Exit;
    en := RegValText(r, 'ProxyEnable') = '1';   {noi18n}
    srv := RegValText(r, 'ProxyServer');        {noi18n}
    pac := RegValText(r, 'AutoConfigURL');      {noi18n}
  finally
    r.Free;
  end;
  if DomainJoined then
  begin
    sev := hsInfo;
    adv := _('Do tổ chức quản lý – thường là proxy của mạng cơ quan.');
  end
  else
  begin
    sev := hsReview;
    adv := _('Nếu không phải bạn đặt: Cài đặt Windows › Mạng & Internet › Proxy – tắt "Dùng máy chủ proxy" hoặc "Dùng tập lệnh thiết lập".');
  end;
  if en and (srv <> '') then
    Add(L, 'proxy', '', '', _('Máy chủ proxy đang bật'), srv, adv, 'HKCU\' + IS_KEY, sev);   {noi18n}
  if pac <> '' then
    Add(L, 'proxy', '', '', _('Tập lệnh thiết lập proxy (PAC)'), pac, adv, 'HKCU\' + IS_KEY, sev);   {noi18n}
end;
{$ELSE}
{$IFDEF DARWIN}
var
  outp, ln, k, v, http, https, pac: string;
  sl: TStringList;
  i, p: Integer;
  httpOn, httpsOn, pacOn: Boolean;
begin
  if RunCapture('/usr/sbin/scutil', ['--proxy'], outp, 10000) <> 0 then   {noi18n}
    Exit;
  httpOn := False; httpsOn := False; pacOn := False;
  http := ''; https := ''; pac := '';
  sl := TStringList.Create;
  try
    sl.Text := outp;
    for i := 0 to sl.Count - 1 do
    begin
      ln := Trim(sl[i]);
      p := Pos(' : ', ln);
      if p = 0 then
        Continue;
      k := Trim(Copy(ln, 1, p - 1));
      v := Trim(Copy(ln, p + 3, MaxInt));
      if k = 'HTTPEnable' then httpOn := v = '1'                       {noi18n}
      else if k = 'HTTPSEnable' then httpsOn := v = '1'                {noi18n}
      else if k = 'ProxyAutoConfigEnable' then pacOn := v = '1'        {noi18n}
      else if k = 'HTTPProxy' then http := v                           {noi18n}
      else if k = 'HTTPSProxy' then https := v                         {noi18n}
      else if k = 'ProxyAutoConfigURLString' then pac := v;            {noi18n}
    end;
  finally
    sl.Free;
  end;
  if httpOn and (http <> '') then
    Add(L, 'proxy', '', '', _('Máy chủ proxy đang bật'), http, _('Xem / tắt ở Cài đặt hệ thống › Mạng › (kết nối) › Chi tiết › Proxy.'), 'scutil --proxy', hsInfo);   {noi18n}
  if httpsOn and (https <> '') and (https <> http) then
    Add(L, 'proxy', '', '', _('Máy chủ proxy đang bật'), https, _('Xem / tắt ở Cài đặt hệ thống › Mạng › (kết nối) › Chi tiết › Proxy.'), 'scutil --proxy', hsInfo);   {noi18n}
  if pacOn and (pac <> '') then
    Add(L, 'proxy', '', '', _('Tập lệnh thiết lập proxy (PAC)'), pac, _('Xem / tắt ở Cài đặt hệ thống › Mạng › (kết nối) › Chi tiết › Proxy.'), 'scutil --proxy', hsInfo);   {noi18n}
end;
{$ELSE}
const
  VARS: array[0..5] of string = ('http_proxy', 'https_proxy', 'all_proxy', 'HTTP_PROXY', 'HTTPS_PROXY', 'ALL_PROXY');   {noi18n}
var
  i: Integer;
  v: string;
  seen: TStringList;
begin
  seen := TStringList.Create;
  try
    for i := Low(VARS) to High(VARS) do
    begin
      v := EnvUtf8(VARS[i]);
      if (v = '') or (seen.IndexOf(v) >= 0) then
        Continue;
      seen.Add(v);
      Add(L, 'proxy', '', '', _('Proxy đặt bằng biến môi trường'), v,   {noi18n}
        _('Đặt trong tệp cấu hình shell hoặc /etc/environment – bình thường nếu bạn dùng proxy; không cần thì xoá dòng đó.'),
        '$' + VARS[i], hsInfo);
    end;
  finally
    seen.Free;
  end;
end;
{$ENDIF}
{$ENDIF}

{ ---------- tệp hosts ---------- }

const
  WELL_KNOWN: array[0..18] of string = ('google.', 'bing.', 'microsoft.', 'windowsupdate.', 'facebook.', 'youtube.',   {noi18n}
    'zalo.', 'vietcombank.', 'techcombank.', 'bidv.', 'vietinbank.', 'mbbank.', 'tpb.', 'acb.', 'paypal.', 'apple.',   {noi18n}
    'icloud.', 'agribank.', 'sacombank.');                                                                              {noi18n}
  SECURITY_LABELS: array[0..7] of string = ('kaspersky', 'avast', 'eset', 'bkav', 'avira', 'bitdefender',   {noi18n}
    'malwarebytes', 'avg');                                                                                    {noi18n}

function LabelMatch(const Name, Pat: string): Boolean;
begin
  // Pat dạng "google." – khớp đầu tên hoặc sau dấu chấm
  Result := AnsiStartsStr(Pat, Name) or (Pos('.' + Pat, Name) > 0);
end;

function IsWellKnown(const Name: string): Boolean;
var
  i: Integer;
begin
  Result := False;
  for i := Low(WELL_KNOWN) to High(WELL_KNOWN) do
    if LabelMatch(Name, WELL_KNOWN[i]) then
      Exit(True);
end;

function IsSecuritySite(const Name: string): Boolean;
var
  i, j: Integer;
  labels: TStringArray;
begin
  if (Name = 'update.microsoft.com') or AnsiEndsStr('.update.microsoft.com', Name) then   {noi18n}
    Exit(True);
  labels := Name.Split(['.']);
  for i := 0 to High(labels) - 1 do   // không tính nhãn cuối (đuôi tên miền)
    for j := Low(SECURITY_LABELS) to High(SECURITY_LABELS) do
      if labels[i] = SECURITY_LABELS[j] then
        Exit(True);
  Result := False;
end;

function IsBlockAddr(const Ip: string): Boolean;
begin
  Result := (Ip = '0.0.0.0') or (Ip = '127.0.0.1') or (Ip = '::') or (Ip = '::1') or (Ip = '0') or   {noi18n}
    (Ip = '0:0:0:0:0:0:0:0') or (Ip = '0:0:0:0:0:0:0:1');   {noi18n}
end;

function MachineNames: TStringArray;
var
  h: string;
begin
  Result := nil;
  {$IFDEF WINDOWS}
  h := LowerCase(EnvUtf8('COMPUTERNAME'));   {noi18n}
  {$ELSE}
  h := LowerCase(Trim(ReadTextFile(SysRoot + '/etc/hostname', 4096)));   {noi18n}
  if h = '' then
    h := LowerCase(GetHostName);
  {$ENDIF}
  if h <> '' then
  begin
    Result := [h];
    if Pos('.', h) > 0 then
      Result := [h, Copy(h, 1, Pos('.', h) - 1)];
  end;
end;

function SkipHostName(const Name, Ip: string; const Own: TStringArray): Boolean;
var
  i: Integer;
begin
  Result := (Name = 'localhost') or (Name = 'localhost.localdomain') or (Name = 'localhost4') or     {noi18n}
    (Name = 'localhost6') or (Name = 'localhost4.localdomain4') or (Name = 'localhost6.localdomain6') or   {noi18n}
    (Name = 'broadcasthost') or (Name = 'local') or AnsiStartsStr('ip6-', Name) or (Ip = '127.0.1.1') or   {noi18n}
    (Name = '0.0.0.0');   {noi18n}
  if not Result then
    for i := 0 to High(Own) do
      if (Name = Own[i]) or AnsiStartsStr(Own[i] + '.', Name) then
        Exit(True);
end;

procedure ScanHosts(var L: THijackItems);
type
  TEnt = record Ip, Name, Line: string; end;
var
  fn, ln, s, advRev, advInfo: string;
  sl: TStringList;
  i, j, p, nBlock, shown, rest: Integer;
  parts: TStringArray;
  ents: array of TEnt;
  own: TStringArray;
  rev: array of Boolean;
  isAdList: Boolean;
begin
  {$IFDEF WINDOWS}
  fn := IncludeTrailingPathDelimiter(EnvUtf8('SystemRoot')) + 'System32\drivers\etc\hosts';   {noi18n}
  advRev := _('Tên này được trỏ tới địa chỉ khác thường – nếu không phải bạn thêm: mở Notepad bằng quyền quản trị, mở tệp hosts và xoá dòng này.');
  advInfo := _('Dòng do bạn hoặc phần mềm thêm (thường để chặn hoặc thử trang web). Không cần thì sửa bằng Notepad chạy với quyền quản trị.');
  {$ELSE}
  fn := SysRoot + '/etc/hosts';   {noi18n}
  advRev := _('Tên này được trỏ tới địa chỉ khác thường – nếu không phải bạn thêm: mở tệp bằng trình soạn thảo với quyền root (sudo) và xoá dòng này.');
  advInfo := _('Dòng do bạn hoặc phần mềm thêm (thường để chặn hoặc thử trang web). Không cần thì sửa tệp với quyền root (sudo).');
  {$ENDIF}
  if not FileExists(fn) then
    Exit;
  own := MachineNames;
  ents := nil;
  sl := TStringList.Create;
  try
    sl.Text := ReadTextFile(fn, 64 * 1024 * 1024);
    for i := 0 to sl.Count - 1 do
    begin
      ln := sl[i];
      p := Pos('#', ln);
      if p > 0 then
        s := Copy(ln, 1, p - 1)
      else
        s := ln;
      s := Trim(StringReplace(s, #9, ' ', [rfReplaceAll]));
      if s = '' then
        Continue;
      parts := s.Split([' '], TStringSplitOptions.ExcludeEmpty);
      if Length(parts) < 2 then
        Continue;
      for j := 1 to High(parts) do
      begin
        if SkipHostName(LowerCase(parts[j]), parts[0], own) then
          Continue;
        SetLength(ents, Length(ents) + 1);
        ents[High(ents)].Ip := parts[0];
        ents[High(ents)].Name := LowerCase(parts[j]);
        ents[High(ents)].Line := Trim(ln);
      end;
    end;
  finally
    sl.Free;
  end;
  if ents = nil then
    Exit;
  nBlock := 0;
  SetLength(rev, Length(ents));
  for i := 0 to High(ents) do
  begin
    if IsBlockAddr(ents[i].Ip) then
      Inc(nBlock);
    rev[i] := IsSecuritySite(ents[i].Name) or (IsWellKnown(ents[i].Name) and not IsBlockAddr(ents[i].Ip));
  end;
  isAdList := nBlock > 50;
  if isAdList then
    Add(L, 'hosts', '', '', Format(_('Danh sách chặn quảng cáo, %d dòng'), [nBlock]), '0.0.0.0 / 127.0.0.1',   {noi18n}
      _('Các tên trỏ về 0.0.0.0 / 127.0.0.1 để chặn quảng cáo – bình thường nếu bạn đã cài danh sách chặn.'), fn, hsInfo);
  shown := 0;
  rest := 0;
  // mục khác thường trước, rồi mục để biết
  for p := 0 to 1 do
    for i := 0 to High(ents) do
    begin
      if (p = 0) <> rev[i] then
        Continue;
      if (p = 1) and isAdList and IsBlockAddr(ents[i].Ip) then
        Continue;
      if shown >= 10 then
      begin
        Inc(rest);
        Continue;
      end;
      Inc(shown);
      if rev[i] and IsSecuritySite(ents[i].Name) then
        Add(L, 'hosts', '', '', _('Tệp hosts chặn hoặc đổi hướng trang cập nhật của phần mềm bảo mật') + ': ' + ents[i].Name,   {noi18n}
          ents[i].Ip + ' ' + ents[i].Name, advRev, fn, hsReview)
      else if rev[i] then
        Add(L, 'hosts', '', '', _('Tệp hosts trỏ tên trang web quen thuộc tới địa chỉ khác') + ': ' + ents[i].Name,   {noi18n}
          ents[i].Ip + ' ' + ents[i].Name, advRev, fn, hsReview)
      else
        Add(L, 'hosts', '', '', _('Dòng thêm trong tệp hosts') + ': ' + ents[i].Name, ents[i].Ip + ' ' + ents[i].Name,   {noi18n}
          advInfo, fn, hsInfo);
    end;
  if rest > 0 then
    Add(L, 'hosts', '', '', Format(_('Còn %d dòng khác trong tệp hosts'), [rest]), '', advInfo, fn, hsInfo);   {noi18n}
end;

{ ---------- chung ---------- }

function HijackScan(Cancel: PBoolean): THijackItems;
begin
  Result := nil;
  GDomainKnown := False;
  try ScanChromium(Result, Cancel); except end;
  if Cancelled(Cancel) then Exit;
  try ScanFirefox(Result, Cancel); except end;
  if Cancelled(Cancel) then Exit;
  try ScanPolicies(Result, Cancel); except end;
  if Cancelled(Cancel) then Exit;
  {$IFDEF WINDOWS}
  try ScanShortcuts(Result, Cancel); except end;
  if Cancelled(Cancel) then Exit;
  {$ENDIF}
  try ScanProxy(Result); except end;
  if Cancelled(Cancel) then Exit;
  try ScanHosts(Result); except end;
end;

function HijackAreaName(const Area: string): string;
begin
  if Area = 'search' then Result := _('Công cụ tìm kiếm')                  {noi18n}
  else if Area = 'homepage' then Result := _('Trang chủ')                  {noi18n}
  else if Area = 'startup' then Result := _('Trang mở khi khởi động')      {noi18n}
  else if Area = 'policy' then Result := _('Chính sách trình duyệt')       {noi18n}
  else if Area = 'shortcut' then Result := _('Lối tắt trình duyệt')        {noi18n}
  else if Area = 'proxy' then Result := _('Proxy')                         {noi18n}
  else if Area = 'hosts' then Result := _('Tệp hosts')                     {noi18n}
  else if Area = 'dns' then Result := _('DNS')                             {noi18n}
  else Result := Area;
end;

end.
