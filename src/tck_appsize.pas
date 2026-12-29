unit tck_appsize;

{ Ứng dụng › Dung lượng ứng dụng: tự tìm ứng dụng nào đang chiếm nhiều chỗ.
  - Danh mục ứng dụng phổ biến (liên lạc, đa phương tiện, trò chơi, trình duyệt, diệt virus, đám mây…) – mỗi mục có
    thư mục dữ liệu, gợi ý cách giảm đúng cách của chính ứng dụng, từ khoá lọc quy tắc dọn (thẻ Chi tiết) và mã mục
    Chuyển sang ổ khác nếu có.
  - Tự phát hiện: các thư mục con lớn trong AppData / ProgramData / ~/.config / ~/Library… không thuộc danh mục
    (gộp theo tên, bóc tên gói Microsoft Store).
  Chỉ đọc: không xoá, không đi theo symlink / junction. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TAppDef = record
    Id, Name, Kind: string;      // Kind: chat · media · games · browser · security · cloud · dev · other
    Paths: TStringArray;         // có biến môi trường, ~, *
    Filter: string;              // từ khoá lọc thẻ Chi tiết ('' = không có quy tắc dọn)
    Reloc: string;               // mã mục Dung lượng › Chuyển sang ổ khác ('' = không)
    Tip: string;                 // cách giảm dung lượng đúng cách (đã dịch)
  end;
  TAppDefs = array of TAppDef;

  TAppUse = record
    Def: Integer;                // chỉ số trong AppCatalog · -1 = tự phát hiện
    Name, Kind, Tip, Filter, Reloc: string;
    Dirs: TStringArray;
    Bytes: Int64;
    Files: Integer;
    Denied: Integer;             // thư mục không đọc được (cần quyền quản trị) – số liệu là tối thiểu
    Newest: TDateTime;           // lần sửa gần nhất của tệp bên trong (0 = không rõ)
    Orphan: Boolean;             // có thể mồ côi: không khớp phần mềm nào đang cài (tck_installed.MarkOrphans)
  end;
  TAppUses = array of TAppUse;

  TAppScanCur = procedure(const Cur: string) of object;

function AppCatalog: TAppDefs;
function AppKindName(const Kind: string): string;
function AppKindIcon(const Kind: string): string;
{ đo từng ứng dụng trong danh mục + tự phát hiện thư mục ≥ MinAuto; xếp giảm dần.
  Cancel: đặt True từ luồng khác để dừng (kết quả là phần đã đo). }
function AppSizeScan(MinAuto: Int64; Cancel: PBoolean; OnCur: TAppScanCur): TAppUses;
{ "5319275A.WhatsAppDesktop_cv1g1gvanyjgm" → "WhatsAppDesktop" }
function PrettyPackageName(const N: string): string;

const
  APP_MIN_AUTO = Int64(300) * 1024 * 1024;

implementation

uses
  StrUtils, Math, tck_i18n, tck_rules, tck_relocate;

procedure Add(var L: TAppDefs; const Id, Name, Kind: string; const Paths: array of string;
  const Filter, Reloc, Tip: string);
var
  d: TAppDef;
  i: Integer;
begin
  d := Default(TAppDef);
  d.Id := Id;
  d.Name := Name;
  d.Kind := Kind;
  SetLength(d.Paths, Length(Paths));
  for i := 0 to High(Paths) do
    d.Paths[i] := Paths[i];
  d.Filter := Filter;
  d.Reloc := Reloc;
  d.Tip := Tip;
  SetLength(L, Length(L) + 1);
  L[High(L)] := d;
end;

function AppCatalog: TAppDefs;
var
  tCache, tGame, tAv, tBrowser: string;
begin
  Result := nil;
  tCache := _('Bộ nhớ đệm tự tạo lại – dọn ở thẻ Dọn tuỳ chọn. Tin nhắn, tài khoản không bị đụng tới.');
  tGame := _('Phần lớn là game đã cài: gỡ game không chơi nữa ngay trong trình chơi game, hoặc chuyển thư viện game sang ổ khác bằng tính năng của trình đó.');
  tAv := _('Dữ liệu nhận diện virus – không xoá. Chỉ nên dùng một phần mềm diệt virus: hai cái chạy song song tốn chỗ, làm máy chậm.');
  tBrowser := _('Hồ sơ trình duyệt: bộ nhớ đệm dọn ở thẻ Dọn tuỳ chọn; mật khẩu, cookie, lịch sử, dấu trang không bị đụng tới.');
  {$IFDEF WINDOWS}
  // liên lạc
  Add(Result, 'zalo', 'Zalo', 'chat', ['%APPDATA%\ZaloPC', '%LOCALAPPDATA%\ZaloPC', '%USERPROFILE%\ZaloReceivedFiles'], 'zalo', '',
    _('Xem chi tiết từng tài khoản và chuyển sang ổ khác ở trang Zalo.'));
  Add(Result, 'telegram', 'Telegram', 'chat', ['%APPDATA%\Telegram Desktop'], 'telegram', 'telegram',
    _('Telegram › Cài đặt › Nâng cao › Quản lý bộ nhớ: đặt giới hạn bộ nhớ đệm và thời gian giữ tệp.'));
  Add(Result, 'discord', 'Discord', 'chat', ['%APPDATA%\discord', '%LOCALAPPDATA%\Discord'], 'discord', '', tCache);
  Add(Result, 'teams', 'Microsoft Teams', 'chat', ['%APPDATA%\Microsoft\Teams', '%LOCALAPPDATA%\Packages\MSTeams_8wekyb3d8bbwe'],
    'teams', '', tCache);
  Add(Result, 'slack', 'Slack', 'chat', ['%APPDATA%\Slack', '%LOCALAPPDATA%\slack'], 'slack', '', tCache);
  Add(Result, 'zoom', 'Zoom', 'chat', ['%APPDATA%\Zoom'], 'zoom', '',
    _('Bản ghi cuộc họp nằm ở Tài liệu\Zoom – xem lại và xoá bản không cần trong Zoom › Bản ghi.'));
  Add(Result, 'viber', 'Viber', 'chat', ['%APPDATA%\ViberPC'], 'viber', '', '');
  Add(Result, 'whatsapp', 'WhatsApp', 'chat', ['%LOCALAPPDATA%\Packages\5319275A.WhatsAppDesktop_cv1g1gvanyjgm'], 'whatsapp', '',
    _('WhatsApp › Cài đặt › Bộ nhớ: xem và xoá tệp lớn theo từng cuộc trò chuyện.'));
  Add(Result, 'messenger', 'Messenger', 'chat', ['%LOCALAPPDATA%\Packages\FACEBOOK.317180B0BB486_8xx8rvfyw5nnt'], '', '', '');
  Add(Result, 'skype', 'Skype', 'chat', ['%APPDATA%\Microsoft\Skype for Desktop', '%LOCALAPPDATA%\Packages\Microsoft.SkypeApp_kzf8qxf38zg5c'],
    'skype', '', '');
  Add(Result, 'signal', 'Signal', 'chat', ['%APPDATA%\Signal'], '', '', '');
  Add(Result, 'line', 'LINE', 'chat', ['%LOCALAPPDATA%\LINE'], '', '', '');
  // đa phương tiện
  Add(Result, 'spotify', 'Spotify', 'media', ['%APPDATA%\Spotify', '%LOCALAPPDATA%\Spotify',
    '%LOCALAPPDATA%\Packages\SpotifyAB.SpotifyMusic_zpdnekdrzrea0'], 'spotify', '',
    _('Spotify › Cài đặt › Bộ nhớ: xoá bộ nhớ đệm; nhạc tải về nghe ngoại tuyến cũng nằm đây.'));
  Add(Result, 'capcut', 'CapCut', 'media', ['%LOCALAPPDATA%\CapCut'], 'capcut', '',
    _('CapCut › Cài đặt › Bộ nhớ đệm: xoá bộ nhớ đệm; dự án cũ không dùng xoá trong CapCut.'));
  Add(Result, 'adobe', 'Adobe', 'media', ['%APPDATA%\Adobe', '%LOCALAPPDATA%\Adobe'], 'adobe', '',
    _('Premiere / After Effects: Tuỳ chọn › Bộ nhớ đệm đa phương tiện – xoá và chuyển sang ổ khác ngay trong ứng dụng.'));
  Add(Result, 'obs', 'OBS Studio', 'media', ['%APPDATA%\obs-studio'], '', '', '');
  Add(Result, 'itunes', 'iTunes / Apple Devices', 'media', ['%APPDATA%\Apple Computer\MobileSync\Backup',
    '%USERPROFILE%\Apple\MobileSync\Backup'], '', 'itunes',
    _('Bản sao lưu iPhone / iPad: xoá bản cũ trong iTunes › Tuỳ chọn › Thiết bị, hoặc chuyển sang ổ khác.'));
  // trò chơi
  Add(Result, 'steam', 'Steam', 'games', ['%PROGRAMFILES(X86)%\Steam'], 'steam', '', tGame);
  Add(Result, 'epic', 'Epic Games', 'games', ['%PROGRAMFILES%\Epic Games', '%LOCALAPPDATA%\EpicGamesLauncher',
    '%PROGRAMDATA%\Epic'], 'epic', '', tGame);
  Add(Result, 'riot', 'Riot Games', 'games', ['%SYSTEMDRIVE%\Riot Games', '%PROGRAMDATA%\Riot Games'], '', '', tGame);
  Add(Result, 'battlenet', 'Battle.net', 'games', ['%PROGRAMFILES(X86)%\Battle.net', '%PROGRAMDATA%\Battle.net',
    '%PROGRAMFILES(X86)%\Overwatch', '%PROGRAMFILES(X86)%\Diablo IV'], '', '', tGame);
  Add(Result, 'ea', 'EA app', 'games', ['%PROGRAMFILES%\EA Games', '%PROGRAMDATA%\EA Desktop', '%LOCALAPPDATA%\Electronic Arts'],
    '', '', tGame);
  Add(Result, 'ubisoft', 'Ubisoft Connect', 'games', ['%PROGRAMFILES(X86)%\Ubisoft'], '', '', tGame);
  Add(Result, 'gog', 'GOG Galaxy', 'games', ['%PROGRAMFILES(X86)%\GOG Galaxy'], '', '', tGame);
  Add(Result, 'xbox', 'Xbox', 'games', ['%SYSTEMDRIVE%\XboxGames'], '', '', tGame);
  Add(Result, 'garena', 'Garena', 'games', ['%SYSTEMDRIVE%\Garena', '%PROGRAMFILES%\Garena', '%PROGRAMFILES(X86)%\Garena',
    '%APPDATA%\Garena'], '', '', tGame);
  Add(Result, 'roblox', 'Roblox', 'games', ['%LOCALAPPDATA%\Roblox'], 'roblox', '', '');
  Add(Result, 'minecraft', 'Minecraft', 'games', ['%APPDATA%\.minecraft'], '', '',
    _('Thế giới đã lưu nằm trong saves – sao lưu trước khi xoá bất cứ thứ gì.'));
  // trình duyệt
  Add(Result, 'chrome', 'Google Chrome', 'browser', ['%LOCALAPPDATA%\Google\Chrome\User Data'], 'chrome', '', tBrowser);
  Add(Result, 'edge', 'Microsoft Edge', 'browser', ['%LOCALAPPDATA%\Microsoft\Edge\User Data'], 'edge', '', tBrowser);
  Add(Result, 'firefox', 'Firefox', 'browser', ['%APPDATA%\Mozilla\Firefox', '%LOCALAPPDATA%\Mozilla\Firefox'], 'firefox', '',
    tBrowser);
  Add(Result, 'coccoc', 'Cốc Cốc', 'browser', ['%LOCALAPPDATA%\CocCoc\Browser\User Data'], 'cốc cốc', '', tBrowser);   {noi18n}
  Add(Result, 'brave', 'Brave', 'browser', ['%LOCALAPPDATA%\BraveSoftware\Brave-Browser\User Data'], 'brave', '', tBrowser);
  Add(Result, 'opera', 'Opera', 'browser', ['%APPDATA%\Opera Software', '%LOCALAPPDATA%\Opera Software'], 'opera', '', tBrowser);
  // diệt virus
  Add(Result, 'defender', 'Microsoft Defender', 'security', ['%PROGRAMDATA%\Microsoft\Windows Defender'], '', '', tAv);
  Add(Result, 'kaspersky', 'Kaspersky', 'security', ['%PROGRAMDATA%\Kaspersky Lab'], '', '', tAv);
  Add(Result, 'avast', 'Avast / AVG', 'security', ['%PROGRAMDATA%\AVAST Software', '%PROGRAMDATA%\AVG'], '', '', tAv);
  Add(Result, 'eset', 'ESET', 'security', ['%PROGRAMDATA%\ESET'], '', '', tAv);
  Add(Result, 'bitdefender', 'Bitdefender', 'security', ['%PROGRAMDATA%\Bitdefender'], '', '', tAv);
  Add(Result, 'norton', 'Norton', 'security', ['%PROGRAMDATA%\Norton', '%PROGRAMDATA%\NortonLifeLock'], '', '', tAv);
  Add(Result, 'mcafee', 'McAfee', 'security', ['%PROGRAMDATA%\McAfee'], '', '', tAv);
  Add(Result, 'malwarebytes', 'Malwarebytes', 'security', ['%PROGRAMDATA%\Malwarebytes'], '', '', tAv);
  Add(Result, 'bkav', 'Bkav', 'security', ['%PROGRAMFILES(X86)%\Bkav', '%PROGRAMFILES%\Bkav', '%PROGRAMDATA%\Bkav'], '', '', tAv);
  // đám mây & văn phòng
  Add(Result, 'onedrive', 'OneDrive', 'cloud', ['%USERPROFILE%\OneDrive'], '', '',
    _('Tệp của bạn. Bật Tệp theo yêu cầu (OneDrive › Cài đặt › Đồng bộ): tệp ít dùng chỉ giữ trên mây, mở mới tải về.'));
  Add(Result, 'gdrive', 'Google Drive', 'cloud', ['%LOCALAPPDATA%\Google\DriveFS'], '', '',
    _('Bộ nhớ đệm của Google Drive: Google Drive › Cài đặt › Truyền trực tuyến tệp thay vì phản chiếu.'));
  Add(Result, 'dropbox', 'Dropbox', 'cloud', ['%USERPROFILE%\Dropbox', '%LOCALAPPDATA%\Dropbox'], '', '',
    _('Tệp của bạn. Dùng Tệp chỉ trên mây (online-only) của Dropbox cho thư mục ít mở.'));
  Add(Result, 'outlook', 'Outlook', 'cloud', ['%LOCALAPPDATA%\Microsoft\Outlook'], '', '',
    _('Tệp OST là bản sao hộp thư: Outlook › Cài đặt tài khoản › giảm "Thư cần giữ ngoại tuyến" (VD 1 năm).'));
  // lập trình
  Add(Result, 'docker', 'Docker Desktop', 'dev', ['%LOCALAPPDATA%\Docker'], 'docker', '',
    _('Ổ ảo của Docker: docker system prune xoá thứ không dùng; Docker Desktop › Troubleshoot › Clean / Purge data.'));
  Add(Result, 'jetbrains', 'JetBrains', 'dev', ['%LOCALAPPDATA%\JetBrains', '%APPDATA%\JetBrains'], 'jetbrains', '', '');
  Add(Result, 'vscode', 'VS Code', 'dev', ['%APPDATA%\Code'], 'code', '', tCache);
  Add(Result, 'androidsdk', 'Android SDK', 'dev', ['%LOCALAPPDATA%\Android\Sdk', '%USERPROFILE%\.android\avd'], 'android',
    'android-sdk', _('Gỡ bản SDK / máy ảo không dùng trong Android Studio › SDK Manager / Device Manager.'));
  Add(Result, 'ollama', 'Ollama', 'dev', ['%USERPROFILE%\.ollama\models'], 'ollama', 'ollama',
    _('Xoá model không dùng: ollama rm <tên>. Xem chi tiết ở thẻ AI & Lập trình.'));
  Add(Result, 'lmstudio', 'LM Studio', 'dev', ['%USERPROFILE%\.lmstudio\models', '%USERPROFILE%\.cache\lm-studio\models'],
    'lm studio', 'lmstudio', '');
  {$ELSE}
  {$IFDEF DARWIN}
  Add(Result, 'telegram', 'Telegram', 'chat', ['~/Library/Application Support/Telegram Desktop',
    '~/Library/Group Containers/6N38VWS5BX.ru.keepcoder.Telegram'], 'telegram', '',
    _('Telegram › Cài đặt › Nâng cao › Quản lý bộ nhớ: đặt giới hạn bộ nhớ đệm và thời gian giữ tệp.'));
  Add(Result, 'discord', 'Discord', 'chat', ['~/Library/Application Support/discord'], 'discord', '', tCache);
  Add(Result, 'slack', 'Slack', 'chat', ['~/Library/Application Support/Slack', '~/Library/Containers/com.tinyspeck.slackmacgap'],
    'slack', '', tCache);
  Add(Result, 'teams', 'Microsoft Teams', 'chat', ['~/Library/Containers/com.microsoft.teams2',
    '~/Library/Application Support/Microsoft/Teams'], 'teams', '', tCache);
  Add(Result, 'zoom', 'Zoom', 'chat', ['~/Library/Application Support/zoom.us'], 'zoom', '', '');
  Add(Result, 'whatsapp', 'WhatsApp', 'chat', ['~/Library/Group Containers/group.net.whatsapp.WhatsApp.shared',
    '~/Library/Containers/net.whatsapp.WhatsApp'], 'whatsapp', '',
    _('WhatsApp › Cài đặt › Bộ nhớ: xem và xoá tệp lớn theo từng cuộc trò chuyện.'));
  Add(Result, 'zalo', 'Zalo', 'chat', ['~/Library/Application Support/ZaloData', '~/Library/Containers/com.vng.zalo'], 'zalo', '', '');
  Add(Result, 'spotify', 'Spotify', 'media', ['~/Library/Application Support/Spotify', '~/Library/Caches/com.spotify.client'],
    'spotify', '', _('Spotify › Cài đặt › Bộ nhớ: xoá bộ nhớ đệm; nhạc tải về nghe ngoại tuyến cũng nằm đây.'));
  Add(Result, 'adobe', 'Adobe', 'media', ['~/Library/Application Support/Adobe', '~/Library/Caches/Adobe'], 'adobe', '', '');
  Add(Result, 'iosbackup', 'iPhone / iPad backups', 'media', ['~/Library/Application Support/MobileSync/Backup'], '', '',
    _('Finder › chọn iPhone › Quản lý bản sao lưu: xoá bản cũ.'));
  Add(Result, 'steam', 'Steam', 'games', ['~/Library/Application Support/Steam'], 'steam', '', tGame);
  Add(Result, 'chrome', 'Google Chrome', 'browser', ['~/Library/Application Support/Google/Chrome', '~/Library/Caches/Google/Chrome'],
    'chrome', '', tBrowser);
  Add(Result, 'firefox', 'Firefox', 'browser', ['~/Library/Application Support/Firefox', '~/Library/Caches/Firefox'], 'firefox', '',
    tBrowser);
  Add(Result, 'edge', 'Microsoft Edge', 'browser', ['~/Library/Application Support/Microsoft Edge'], 'edge', '', tBrowser);
  Add(Result, 'xcode', 'Xcode', 'dev', ['~/Library/Developer'], 'xcode', '',
    _('Xcode › Settings › Platforms: gỡ bản giả lập không dùng; DerivedData dọn ở thẻ Dọn tuỳ chọn.'));
  Add(Result, 'docker', 'Docker Desktop', 'dev', ['~/Library/Containers/com.docker.docker'], 'docker', '',
    _('Ổ ảo của Docker: docker system prune xoá thứ không dùng; Docker Desktop › Troubleshoot › Clean / Purge data.'));
  Add(Result, 'ollama', 'Ollama', 'dev', ['~/.ollama/models'], 'ollama', 'ollama',
    _('Xoá model không dùng: ollama rm <tên>. Xem chi tiết ở thẻ AI & Lập trình.'));
  {$ELSE}
  Add(Result, 'telegram', 'Telegram', 'chat', ['~/.local/share/TelegramDesktop', '~/.var/app/org.telegram.desktop'], 'telegram', '',
    _('Telegram › Cài đặt › Nâng cao › Quản lý bộ nhớ: đặt giới hạn bộ nhớ đệm và thời gian giữ tệp.'));
  Add(Result, 'discord', 'Discord', 'chat', ['~/.config/discord', '~/.var/app/com.discordapp.Discord'], 'discord', '', tCache);
  Add(Result, 'slack', 'Slack', 'chat', ['~/.config/Slack', '~/.var/app/com.slack.Slack'], 'slack', '', tCache);
  Add(Result, 'zoom', 'Zoom', 'chat', ['~/.zoom', '~/.var/app/us.zoom.Zoom'], 'zoom', '', '');
  Add(Result, 'spotify', 'Spotify', 'media', ['~/.cache/spotify', '~/.config/spotify', '~/.var/app/com.spotify.Client'], 'spotify', '',
    _('Spotify › Cài đặt › Bộ nhớ: xoá bộ nhớ đệm; nhạc tải về nghe ngoại tuyến cũng nằm đây.'));
  Add(Result, 'steam', 'Steam', 'games', ['~/.local/share/Steam', '~/.var/app/com.valvesoftware.Steam'], 'steam', '', tGame);
  Add(Result, 'lutris', 'Lutris / Wine', 'games', ['~/Games', '~/.wine'], '', '', tGame);
  Add(Result, 'minecraft', 'Minecraft', 'games', ['~/.minecraft'], '', '',
    _('Thế giới đã lưu nằm trong saves – sao lưu trước khi xoá bất cứ thứ gì.'));
  Add(Result, 'chrome', 'Google Chrome', 'browser', ['~/.config/google-chrome', '~/.cache/google-chrome'], 'chrome', '', tBrowser);
  Add(Result, 'chromium', 'Chromium', 'browser', ['~/.config/chromium', '~/.cache/chromium', '~/snap/chromium'], 'chromium', '',
    tBrowser);
  Add(Result, 'firefox', 'Firefox', 'browser', ['~/.mozilla/firefox', '~/.cache/mozilla', '~/snap/firefox'], 'firefox', '', tBrowser);
  Add(Result, 'brave', 'Brave', 'browser', ['~/.config/BraveSoftware', '~/.cache/BraveSoftware'], 'brave', '', tBrowser);
  Add(Result, 'vscode', 'VS Code', 'dev', ['~/.config/Code', '~/.vscode'], 'code', '', tCache);
  Add(Result, 'jetbrains', 'JetBrains', 'dev', ['~/.cache/JetBrains', '~/.local/share/JetBrains'], 'jetbrains', '', '');
  Add(Result, 'androidsdk', 'Android SDK', 'dev', ['~/Android/Sdk', '~/.android/avd'], 'android', 'android-sdk',
    _('Gỡ bản SDK / máy ảo không dùng trong Android Studio › SDK Manager / Device Manager.'));
  Add(Result, 'ollama', 'Ollama', 'dev', ['~/.ollama/models', '/usr/share/ollama/.ollama/models'], 'ollama', 'ollama',
    _('Xoá model không dùng: ollama rm <tên>. Xem chi tiết ở thẻ AI & Lập trình.'));
  Add(Result, 'flatpak', 'Flatpak', 'other', ['~/.local/share/flatpak'], 'flatpak', '',
    _('Gỡ runtime không còn ứng dụng nào dùng: flatpak uninstall --unused.'));
  Add(Result, 'snap', 'Snap', 'other', ['~/snap'], 'snap', '', '');
  {$ENDIF}
  {$ENDIF}
end;

function AppKindName(const Kind: string): string;
begin
  case Kind of
    'chat': Result := _('Liên lạc');
    'media': Result := _('Đa phương tiện');
    'games': Result := _('Trò chơi');
    'browser': Result := _('Trình duyệt');
    'security': Result := _('Diệt virus');
    'cloud': Result := _('Đám mây & văn phòng');
    'dev': Result := _('Lập trình & AI');
  else
    Result := _('Khác');
  end;
end;

function AppKindIcon(const Kind: string): string;
begin
  case Kind of
    'chat': Result := 'message-circle';
    'media': Result := 'clapperboard';
    'games': Result := 'gamepad-2';
    'browser': Result := 'globe';
    'security': Result := 'shield-check';
    'cloud': Result := 'cloud-download';
    'dev': Result := 'terminal';
  else
    Result := 'app-window';
  end;
end;

function PrettyPackageName(const N: string): string;
var
  p: Integer;
begin
  Result := N;
  p := RPos('_', Result);
  if (p > 0) and (Length(Result) - p = 13) then   // _8wekyb3d8bbwe – mã nhà phát hành 13 ký tự
    Result := Copy(Result, 1, p - 1);
  p := Pos('.', Result);
  if (p > 0) and (p < Length(Result)) then
    Result := Copy(Result, p + 1, MaxInt);
  if Result = '' then
    Result := N;
end;

{ ---------- đo ---------- }

type
  TWalker = object
    Cancel: PBoolean;
    OnCur: TAppScanCur;
    Bytes: Int64;
    Files, Denied: Integer;
    Ticks: Integer;
    Newest: LongInt;
    procedure Walk(const D: string; Depth: Integer);
  end;

procedure TWalker.Walk(const D: string; Depth: Integer);
var
  sr: TSearchRec;
begin
  if (Depth > 64) or ((Cancel <> nil) and Cancel^) then
    Exit;
  Inc(Ticks);
  if Assigned(OnCur) and (Ticks mod 200 = 0) then
    OnCur(D);
  if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile or faDirectory or faSymLink{%H-}, sr) = 0 then
  begin
    repeat
      if (sr.Name = '.') or (sr.Name = '..') or (sr.Name = '.tck-quarantine') then
        Continue;
      if IsLinkEntry(sr.Attr) then
        Continue
      else if (sr.Attr and faDirectory) <> 0 then
        Walk(IncludeTrailingPathDelimiter(D) + sr.Name, Depth + 1)
      else
      begin
        Inc(Bytes, sr.Size);
        Inc(Files);
        if sr.Time > Newest then
          Newest := sr.Time;
      end;
    until ((Cancel <> nil) and Cancel^) or (FindNext(sr) <> 0);
    SysUtils.FindClose(sr);
  end
  else if DirectoryExists(D) then
    Inc(Denied);
end;

function NormDir(const D: string): string;
begin
  Result := ExcludeTrailingPathDelimiter(ExpandFileName(D));
  {$IFDEF WINDOWS}
  Result := LowerCase(Result);
  {$ENDIF}
end;

function Inside(const Child, Parent: string): Boolean;
begin
  Result := (Child = Parent) or AnsiStartsStr(IncludeTrailingPathDelimiter(Parent), Child);
end;

function ExpandAll(const P: string): TStringArray;
var
  e, g: TStringArray;
  x, y: string;
begin
  Result := nil;
  e := ExpandRulePath(P);
  for x in e do
    if Pos('*', x) > 0 then
    begin
      g := ExpandGlobDirs(x);
      for y in g do
      begin
        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := y;
      end;
    end
    else if DirectoryExists(x) then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := ExcludeTrailingPathDelimiter(x);
    end;
end;

{ thư mục gốc để tự phát hiện; Container = các thư mục con bên trong là từng ứng dụng (gói Store, Programs) }
procedure AutoBases(out Bases: TStringArray);
  procedure B(const P: string);
  var
    e: TStringArray;
    x: string;
  begin
    e := ExpandRulePath(P);
    for x in e do
      if DirectoryExists(x) then
      begin
        SetLength(Bases, Length(Bases) + 1);
        Bases[High(Bases)] := ExcludeTrailingPathDelimiter(x);
      end;
  end;
begin
  Bases := nil;
  {$IFDEF WINDOWS}
  B('%APPDATA%');
  B('%LOCALAPPDATA%');
  B('%LOCALAPPDATA%\Packages');
  B('%LOCALAPPDATA%\Programs');
  B('%USERPROFILE%\AppData\LocalLow');   // game Unity…
  B('%PROGRAMDATA%');
  {$ELSE}
  {$IFDEF DARWIN}
  B('~/Library/Application Support');
  B('~/Library/Caches');
  B('~/Library/Containers');
  B('~/Library/Group Containers');
  {$ELSE}
  B('~/.config');
  B('~/.local/share');
  B('~/.cache');
  B('~/.var/app');
  B('~/snap');
  {$ENDIF}
  {$ENDIF}
end;

{ thư mục con của gốc không tự phát hiện: chính là một gốc khác / thư mục hệ thống / tạm (đã có quy tắc dọn) }
function SkipAuto(const LowerName: string): Boolean;
begin
  Result := (LowerName = 'packages') or (LowerName = 'programs') or (LowerName = 'temp') or (LowerName = 'microsoft') or
    (LowerName = 'tcleankit') or (LowerName = 'tinsoftware') or (LowerName = 'trash') or (LowerName = 'thumbnails') or
    (LowerName = 'package cache') or (LowerName = 'crashdumps') or (LowerName = 'd3dscache') or (LowerName = 'flatpak') or
    (LowerName = 'apple');
end;

function AppSizeScan(MinAuto: Int64; Cancel: PBoolean; OnCur: TAppScanCur): TAppUses;
var
  cat: TAppDefs;
  claimed: TStringArray;       // thư mục đã thuộc danh mục (chuẩn hoá)
  claimedBytes: array of Int64;
  bases, kids: TStringArray;
  i, j, k: Integer;
  p, d, nd, nm: string;
  w: TWalker;
  u: TAppUse;
  sr: TSearchRec;
  autoMap: TStringList;         // tên thường → chỉ số trong Result
  sub: Int64;
  tmp: TAppUse;

  function Stopped: Boolean;
  begin
    Result := (Cancel <> nil) and Cancel^;
  end;

  procedure Measure(const Dir: string; out Bytes: Int64; out Files, Denied: Integer);
  begin
    w.Newest := 0;
    w.Cancel := Cancel;
    w.OnCur := OnCur;
    w.Bytes := 0;
    w.Files := 0;
    w.Denied := 0;
    w.Ticks := 0;
    if Assigned(OnCur) then
      OnCur(Dir);
    w.Walk(Dir, 0);
    Bytes := w.Bytes;
    Files := w.Files;
    Denied := w.Denied;
  end;

  function IsClaimed(const N: string): Boolean;
  var
    c: string;
  begin
    for c in claimed do
      if Inside(N, c) then
        Exit(True);
    Result := False;
  end;

  function IsBase(const N: string): Boolean;
  var
    c: string;
  begin
    for c in bases do
      if NormDir(c) = N then
        Exit(True);
    Result := False;
  end;

var
  bb: Int64;
  ff, dd: Integer;
begin
  Result := nil;
  claimed := nil;
  claimedBytes := nil;
  cat := AppCatalog;
  // 1. danh mục
  for i := 0 to High(cat) do
  begin
    if Stopped then
      Break;
    u := Default(TAppUse);
    u.Def := i;
    u.Name := cat[i].Name;
    u.Kind := cat[i].Kind;
    u.Tip := cat[i].Tip;
    u.Filter := cat[i].Filter;
    u.Reloc := cat[i].Reloc;
    for p in cat[i].Paths do
      for d in ExpandAll(p) do
      begin
        nd := NormDir(d);
        if IsClaimed(nd) then
          Continue;   // trùng / nằm trong thư mục đã đo
        Measure(d, bb, ff, dd);
        Inc(u.Bytes, bb);
        Inc(u.Files, ff);
        Inc(u.Denied, dd);
        SetLength(u.Dirs, Length(u.Dirs) + 1);
        u.Dirs[High(u.Dirs)] := d;
        SetLength(claimed, Length(claimed) + 1);
        claimed[High(claimed)] := nd;
        SetLength(claimedBytes, Length(claimedBytes) + 1);
        claimedBytes[High(claimedBytes)] := bb;
      end;
    if (Length(u.Dirs) > 0) and (u.Bytes > 0) then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := u;
    end;
  end;
  // 2. tự phát hiện
  AutoBases(bases);
  autoMap := TStringList.Create;
  try
    autoMap.Sorted := True;
    for i := 0 to High(bases) do
    begin
      if Stopped then
        Break;
      kids := nil;
      if FindFirst(IncludeTrailingPathDelimiter(bases[i]) + '*', faDirectory or faSymLink{%H-}, sr) = 0 then
      begin
        repeat
          if (sr.Name = '.') or (sr.Name = '..') or (sr.Name = '.tck-quarantine') or ((sr.Attr and faDirectory) = 0) or IsLinkEntry(sr.Attr) then
            Continue;
          if SkipAuto(LowerCase(sr.Name)) then
            Continue;
          SetLength(kids, Length(kids) + 1);
          kids[High(kids)] := IncludeTrailingPathDelimiter(bases[i]) + sr.Name;
        until FindNext(sr) <> 0;
        SysUtils.FindClose(sr);
      end;
      for d in kids do
      begin
        if Stopped then
          Break;
        nd := NormDir(d);
        if IsClaimed(nd) or IsBase(nd) then
          Continue;
        Measure(d, bb, ff, dd);
        // trừ phần của ứng dụng trong danh mục nằm bên trong (VD Google → Chrome)
        sub := 0;
        for k := 0 to High(claimed) do
          if Inside(claimed[k], nd) then
            Inc(sub, claimedBytes[k]);
        bb := Max(0, bb - sub);
        if bb < MinAuto div 4 then
          Continue;   // quá nhỏ kể cả khi gộp
        nm := ExtractFileName(d);
        {$IFDEF WINDOWS}
        if SameText(ExtractFileName(ExcludeTrailingPathDelimiter(bases[i])), 'Packages') then
          nm := PrettyPackageName(nm);
        {$ENDIF}
        if (nm <> '') and (nm[1] = '.') then
          nm := Copy(nm, 2, MaxInt);
        k := autoMap.IndexOf(LowerCase(nm));
        if k < 0 then
        begin
          u := Default(TAppUse);
          u.Def := -1;
          u.Name := nm;
          u.Kind := 'other';
          SetLength(Result, Length(Result) + 1);
          Result[High(Result)] := u;
          autoMap.AddObject(LowerCase(nm), TObject(PtrInt(High(Result))));
          k := High(Result);
        end
        else
          k := PtrInt(autoMap.Objects[k]);
        Inc(Result[k].Bytes, bb);
        Inc(Result[k].Files, ff);
        Inc(Result[k].Denied, dd);
        if w.Newest > 0 then
          Result[k].Newest := Max(Result[k].Newest, FileDateToDateTime(w.Newest));
        SetLength(Result[k].Dirs, Length(Result[k].Dirs) + 1);
        Result[k].Dirs[High(Result[k].Dirs)] := d;
      end;
    end;
  finally
    autoMap.Free;
  end;
  // bỏ mục tự phát hiện nhỏ hơn ngưỡng (sau khi gộp)
  j := 0;
  for i := 0 to High(Result) do
    if (Result[i].Def >= 0) or (Result[i].Bytes >= MinAuto) then
    begin
      Result[j] := Result[i];
      Inc(j);
    end;
  SetLength(Result, j);
  // xếp giảm dần theo dung lượng
  for i := 1 to High(Result) do
  begin
    tmp := Result[i];
    j := i - 1;
    while (j >= 0) and (Result[j].Bytes < tmp.Bytes) do
    begin
      Result[j + 1] := Result[j];
      Dec(j);
    end;
    Result[j + 1] := tmp;
  end;
end;

end.
