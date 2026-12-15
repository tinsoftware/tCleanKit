{ tCleanKit – Dung lượng › Chuyển sang ổ khác: chuyển thư mục dữ liệu lớn của ứng dụng (kho model AI, bản sao lưu iPhone,
  bộ đệm gói lập trình, Telegram…) sang ổ khác rồi đặt liên kết thư mục ở chỗ cũ – Windows: junction (mklink /J),
  Linux / macOS: liên kết tượng trưng (symlink). Ứng dụng vẫn thấy đường dẫn cũ. Có kiểm tra, ghi nhật ký và đưa về.

  Trình tự (dùng chung cho Zalo – tck_zalo): ứng dụng phải đóng → chỗ cũ chưa là liên kết → ổ đích khác ổ hiện tại,
  không phải ổ rời / ổ mạng, đủ chỗ (+512 MB) → chép (giữ ngày sửa, thuộc tính) → so số tệp & dung lượng → đổi tên bản cũ
  thành .tck-old → tạo liên kết → xoá bản cũ. Lỗi ở bước nào thì trả lại như cũ. Thư mục có liên kết bên trong
  (Windows) thì từ chối – chép sẽ làm hỏng liên kết đó.

  Mỗi mục trong danh mục ghi cả **cách chính thức** (biến môi trường / cài đặt của chính ứng dụng) – nếu ứng dụng có cách
  riêng thì nên dùng cách đó; liên kết thư mục là cách chung cho ứng dụng không có tuỳ chọn.
  Không phụ thuộc LCL. }
unit tck_relocate;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TMoveProgress = procedure(const Cur: string; Done, Total: Int64) of object;

  TRelocItem = record
    Id: string;          // khoá ổn định (CLI --move <id>)
    App: string;         // tên ứng dụng (tên riêng, không dịch)
    Folder: string;      // tên thư mục con ở ổ đích: <đích>\<Folder>\<tên thư mục gốc>
    Desc: string;        // nội dung thư mục (đã dịch)
    Official: string;    // cách chính thức của ứng dụng (đã dịch; '' nếu không có)
    Paths: TStringArray; // các vị trí có thể có (biến môi trường như bộ quy tắc) – lấy vị trí đầu tiên có thật
    Procs: TStringArray; // tiến trình phải đóng
  end;
  TRelocItems = array of TRelocItem;

  TRelocState = record
    Item: TRelocItem;
    Dir: string;         // vị trí thật trên máy ('' = không thấy)
    Bytes: Int64;
    Files: Integer;
    Linked: Boolean;     // đã chuyển (là junction / symlink)
    Target: string;
    Running: string;     // tiến trình đang chạy (phải đóng trước khi chuyển)
  end;
  TRelocStates = array of TRelocState;

{ danh mục cho hệ điều hành này }
function RelocCatalog: TRelocItems;
function RelocFind(const Id: string): Integer;
{ đo từng mục có trên máy (có thể mất vài giây – chạy ở luồng nền) }
function RelocScan: TRelocStates;
{ thư mục đích đề xuất cho một mục: <DestRoot>\<Folder>\<tên thư mục gốc> }
function RelocDest(const Item: TRelocItem; const Src, DestRoot: string): string;

{ chuyển Src → Dst rồi tạo liên kết ở Src. Procs: tiến trình phải đóng; AppLabel: tên ứng dụng trong thông báo;
  LogName: tệp nhật ký trong DataDir. }
function RelocMove(const Src, Dst: string; const Procs: array of string; const AppLabel, LogName: string;
  OnProgress: TMoveProgress; out Err: string): Boolean;
{ đưa dữ liệu về chỗ cũ (bỏ liên kết) }
function RelocBack(const Src: string; const Procs: array of string; const AppLabel, LogName: string;
  OnProgress: TMoveProgress; out Err: string): Boolean;

{ thư mục là junction / liên kết – trả đích }
function LinkTarget(const Dir: string; out Target: string): Boolean;
{ đo thư mục (không đi theo liên kết) }
procedure DirStats(const Dir: string; out Bytes: Int64; out Files: Integer);
{ như DirStats, đếm cả liên kết bên trong }
procedure DirStatsEx(const Dir: string; out Bytes: Int64; out Files, Links: Integer);
{ hai đường dẫn cùng một ổ / phân vùng (đường dẫn chưa có thì xét thư mục cha có thật) }
function SameVolume(const A, B: string): Boolean;
{ ổ rời / ổ mạng – không nên làm nơi chứa dữ liệu ứng dụng }
function IsRemovableOrRemote(const Dir: string): Boolean;
function KillTreeDir(const Dir: string): Boolean;
{ mục là liên kết – Windows: chỉ thư mục reparse (tệp nén WOF / OneDrive là tệp thường) }
function IsLinkEntry(const Attr: LongInt): Boolean;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  {$IFDEF UNIX}BaseUnix,{$ENDIF}
  StrUtils, tck_sys, tck_i18n, tck_rules, tck_scan;

const
  SPARE = Int64(512) * 1024 * 1024;

{ ---------- danh mục ---------- }

procedure Add(var L: TRelocItems; const Id, App, Folder, Desc, Official: string; const Paths, Procs: array of string);
var
  it: TRelocItem;
  i: Integer;
begin
  it := Default(TRelocItem);
  it.Id := Id;
  it.App := App;
  it.Folder := Folder;
  it.Desc := Desc;
  it.Official := Official;
  SetLength(it.Paths, Length(Paths));
  for i := 0 to High(Paths) do
    it.Paths[i] := Paths[i];
  SetLength(it.Procs, Length(Procs));
  for i := 0 to High(Procs) do
    it.Procs[i] := Procs[i];
  SetLength(L, Length(L) + 1);
  L[High(L)] := it;
end;

function RelocCatalog: TRelocItems;
begin
  Result := nil;
  {$IFDEF WINDOWS}
  Add(Result, 'ollama', 'Ollama', 'Ollama', _('Kho model AI của Ollama'),
    _('Biến môi trường OLLAMA_MODELS (đặt xong khởi động lại Ollama)'),
    ['~\.ollama\models'], ['ollama.exe', 'ollama app.exe']);   {noi18n}
  Add(Result, 'lmstudio', 'LM Studio', 'LM Studio', _('Kho model AI của LM Studio'),
    _('LM Studio › My Models › đổi thư mục chứa model'),
    ['~\.lmstudio\models', '~\.cache\lm-studio\models'], ['LM Studio.exe']);   {noi18n}
  Add(Result, 'huggingface', 'Hugging Face', 'HuggingFace', _('Model và bộ dữ liệu tải bằng thư viện Hugging Face'),
    _('Biến môi trường HF_HOME'), ['%HF_HOME%'], []);   {noi18n}
  Add(Result, 'itunes', 'iTunes / Apple Devices', 'Apple', _('Bản sao lưu iPhone / iPad'), '',
    ['%APPDATA%\Apple Computer\MobileSync\Backup', '~\Apple\MobileSync\Backup'],
    ['iTunes.exe', 'AppleDevices.exe']);   {noi18n}
  Add(Result, 'telegram', 'Telegram Desktop', 'Telegram', _('Dữ liệu và bộ đệm Telegram (tdata)'), '',
    ['%APPDATA%\Telegram Desktop\tdata'], ['Telegram.exe']);   {noi18n}
  Add(Result, 'android-sdk', 'Android SDK', 'Android', _('Android SDK (công cụ, nền tảng, ảnh hệ thống máy ảo)'),
    _('Android Studio › Settings › Android SDK Location'),
    ['%LOCALAPPDATA%\Android\Sdk'], ['studio64.exe', 'adb.exe', 'emulator.exe', 'qemu-system-x86_64.exe']);   {noi18n}
  Add(Result, 'android-avd', 'Android Emulator', 'Android', _('Máy ảo Android (AVD)'),
    _('Biến môi trường ANDROID_AVD_HOME'), ['~\.android\avd'],
    ['studio64.exe', 'emulator.exe', 'qemu-system-x86_64.exe']);   {noi18n}
  Add(Result, 'gradle', 'Gradle', 'Gradle', _('Bộ đệm thư viện và bản phân phối Gradle'),
    _('Biến môi trường GRADLE_USER_HOME'), ['~\.gradle'], ['java.exe', 'studio64.exe']);   {noi18n}
  Add(Result, 'nuget', 'NuGet', 'NuGet', _('Kho gói NuGet (.NET)'), _('Biến môi trường NUGET_PACKAGES'),
    ['~\.nuget\packages'], ['devenv.exe', 'dotnet.exe', 'MSBuild.exe']);   {noi18n}
  Add(Result, 'npm', 'npm', 'npm', _('Bộ đệm gói npm'), _('Lệnh npm config set cache <thư mục>'),
    ['%LOCALAPPDATA%\npm-cache'], ['node.exe']);   {noi18n}
  Add(Result, 'pip', 'pip', 'pip', _('Bộ đệm gói pip (Python)'), _('Biến môi trường PIP_CACHE_DIR'),
    ['%LOCALAPPDATA%\pip\cache'], ['python.exe', 'pip.exe']);   {noi18n}
  {$ELSE}
  Add(Result, 'ollama', 'Ollama', 'Ollama', _('Kho model AI của Ollama'),
    _('Biến môi trường OLLAMA_MODELS (đặt xong khởi động lại Ollama)'), ['~/.ollama/models'], ['ollama']);   {noi18n}
  Add(Result, 'lmstudio', 'LM Studio', 'LM Studio', _('Kho model AI của LM Studio'),
    _('LM Studio › My Models › đổi thư mục chứa model'),
    ['~/.lmstudio/models', '~/.cache/lm-studio/models'], ['LM Studio', 'lm-studio']);   {noi18n}
  Add(Result, 'huggingface', 'Hugging Face', 'HuggingFace', _('Model và bộ dữ liệu tải bằng thư viện Hugging Face'),
    _('Biến môi trường HF_HOME'), ['%HF_HOME%', '~/.cache/huggingface'], []);   {noi18n}
  {$IFDEF DARWIN}
  Add(Result, 'android-sdk', 'Android SDK', 'Android', _('Android SDK (công cụ, nền tảng, ảnh hệ thống máy ảo)'),
    _('Android Studio › Settings › Android SDK Location'), ['~/Library/Android/sdk'],
    ['studio', 'adb', 'emulator']);   {noi18n}
  {$ELSE}
  Add(Result, 'android-sdk', 'Android SDK', 'Android', _('Android SDK (công cụ, nền tảng, ảnh hệ thống máy ảo)'),
    _('Android Studio › Settings › Android SDK Location'), ['~/Android/Sdk'], ['studio', 'adb', 'emulator']);   {noi18n}
  {$ENDIF}
  Add(Result, 'android-avd', 'Android Emulator', 'Android', _('Máy ảo Android (AVD)'),
    _('Biến môi trường ANDROID_AVD_HOME'), ['~/.android/avd'], ['emulator', 'qemu-system-x86_64']);   {noi18n}
  Add(Result, 'gradle', 'Gradle', 'Gradle', _('Bộ đệm thư viện và bản phân phối Gradle'),
    _('Biến môi trường GRADLE_USER_HOME'), ['~/.gradle'], ['java']);   {noi18n}
  Add(Result, 'npm', 'npm', 'npm', _('Bộ đệm gói npm'), _('Lệnh npm config set cache <thư mục>'),
    ['~/.npm'], ['node']);   {noi18n}
  {$ENDIF}
end;

var
  CatalogCache: TRelocItems;

function RelocFind(const Id: string): Integer;
var
  i: Integer;
begin
  if CatalogCache = nil then
    CatalogCache := RelocCatalog;
  for i := 0 to High(CatalogCache) do
    if SameText(CatalogCache[i].Id, Id) then
      Exit(i);
  Result := -1;
end;

function FirstExisting(const Paths: TStringArray): string;
var
  p, x: string;
  ex: TStringArray;
begin
  Result := '';
  for p in Paths do
  begin
    ex := ExpandRulePath(p);
    for x in ex do
      if (x <> '') and DirectoryExists(x) then
        Exit(ExcludeTrailingPathDelimiter(x));
  end;
end;

function RelocScan: TRelocStates;
var
  cat: TRelocItems;
  it: TRelocItem;
  st: TRelocState;
begin
  Result := nil;
  cat := RelocCatalog;
  for it in cat do
  begin
    st := Default(TRelocState);
    st.Item := it;
    st.Dir := FirstExisting(it.Paths);
    if st.Dir = '' then
      Continue;
    st.Linked := LinkTarget(st.Dir, st.Target);
    if st.Linked and (st.Target <> '') then
      DirStats(st.Target, st.Bytes, st.Files)
    else
      DirStats(st.Dir, st.Bytes, st.Files);
    st.Running := RunningOf(it.Procs);
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := st;
  end;
end;

function RelocDest(const Item: TRelocItem; const Src, DestRoot: string): string;
begin
  Result := IncludeTrailingPathDelimiter(DestRoot);
  if Item.Folder <> '' then
    Result := Result + Item.Folder + PathDelim;
  Result := Result + ExtractFileName(ExcludeTrailingPathDelimiter(Src));
end;

{ ---------- đo, liên kết ---------- }

{ mục là liên kết (không đi theo, không chép nội dung). Windows: chỉ thư mục reparse (junction / symlink thư mục) –
  tệp reparse thường là tệp nén WOF (compact), tệp OneDrive, tệp khử trùng lặp… đọc được như tệp thường nên vẫn chép. }
function IsLinkEntry(const Attr: LongInt): Boolean;
begin
  Result := (Attr and faSymLink{%H-}) <> 0;
  {$IFDEF WINDOWS}
  Result := Result and ((Attr and faDirectory) <> 0);
  {$ENDIF}
end;

procedure DirStatsEx(const Dir: string; out Bytes: Int64; out Files, Links: Integer);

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
        if IsLinkEntry(sr.Attr) then
          Inc(Links)
        else if (sr.Attr and faDirectory) <> 0 then
          Walk(IncludeTrailingPathDelimiter(D) + sr.Name, Depth + 1)
        else
        begin
          Inc(Bytes, sr.Size);
          Inc(Files);
        end;
      until FindNext(sr) <> 0;
      SysUtils.FindClose(sr);
    end;
  end;

begin
  Bytes := 0;
  Files := 0;
  Links := 0;
  if DirectoryExists(Dir) then
    Walk(Dir, 0);
end;

procedure DirStats(const Dir: string; out Bytes: Int64; out Files: Integer);
var
  l: Integer;
begin
  DirStatsEx(Dir, Bytes, Files, l);
end;

{$IFDEF WINDOWS}
function GetFinalPathNameByHandleW(hFile: THandle; lpszFilePath: PWideChar; cchFilePath, dwFlags: DWORD): DWORD; stdcall;
  external 'kernel32.dll';
{$ENDIF}

function LinkTarget(const Dir: string; out Target: string): Boolean;
{$IFDEF WINDOWS}
var
  a: DWORD;
  h: THandle;
  buf: array[0..1023] of WideChar;
  n: DWORD;
  w: UnicodeString;
begin
  Target := '';
  a := GetFileAttributesW(PWideChar(UnicodeString(ExcludeTrailingPathDelimiter(Dir))));
  Result := (a <> INVALID_FILE_ATTRIBUTES) and ((a and FILE_ATTRIBUTE_REPARSE_POINT) <> 0);
  if not Result then
    Exit;
  h := CreateFileW(PWideChar(UnicodeString(Dir)), 0, FILE_SHARE_READ or FILE_SHARE_WRITE or FILE_SHARE_DELETE, nil,
    OPEN_EXISTING, FILE_FLAG_BACKUP_SEMANTICS, 0);
  if h = INVALID_HANDLE_VALUE then
    Exit;
  try
    n := GetFinalPathNameByHandleW(h, @buf[0], Length(buf), 0);
    if (n > 0) and (n < Length(buf)) then
    begin
      SetString(w, PWideChar(@buf[0]), n);
      if Copy(w, 1, 4) = '\\?\' then
        Delete(w, 1, 4);
      Target := UTF8Encode(w);
    end;
  finally
    CloseHandle(h);
  end;
end;
{$ELSE}
var
  r: RawByteString;
begin
  r := '';
  Result := FileGetSymLinkTarget(ExcludeTrailingPathDelimiter(Dir), r);
  if Result and (r <> '') and (r[1] <> '/') then
    r := ExpandFileName(IncludeTrailingPathDelimiter(ExtractFileDir(ExcludeTrailingPathDelimiter(Dir))) + r);
  Target := r;
end;
{$ENDIF}

function ExistingAncestor(const P: string): string;
begin
  Result := ExcludeTrailingPathDelimiter(ExpandFileName(P));
  while (Result <> '') and not DirectoryExists(Result) and (ExtractFileDir(Result) <> Result) do
    Result := ExtractFileDir(Result);
end;

function SameVolume(const A, B: string): Boolean;
{$IFDEF WINDOWS}
begin
  Result := SameText(ExtractFileDrive(ExpandFileName(A)), ExtractFileDrive(ExpandFileName(B)));
end;
{$ELSE}
var
  sa, sb: Stat;
begin
  Result := False;
  if (fpStat(PChar(ExistingAncestor(A)), sa) = 0) and (fpStat(PChar(ExistingAncestor(B)), sb) = 0) then
    Result := sa.st_dev = sb.st_dev;
end;
{$ENDIF}

function IsRemovableOrRemote(const Dir: string): Boolean;
{$IFDEF WINDOWS}
var
  t: UINT;
  d: string;
begin
  d := ExtractFileDrive(ExpandFileName(Dir));
  if (d = '') or (Copy(d, 1, 2) = '\\') then
    Exit(True);   // đường dẫn mạng \\máy\chia-sẻ
  t := GetDriveTypeW(PWideChar(UnicodeString(IncludeTrailingPathDelimiter(d))));
  Result := (t = DRIVE_REMOVABLE) or (t = DRIVE_REMOTE) or (t = DRIVE_CDROM) or (t = DRIVE_NO_ROOT_DIR);
end;
{$ELSE}
begin
  Result := False;   // Linux / macOS: không phân biệt được chắc chắn – người dùng tự chọn
end;
{$ENDIF}

{ ---------- chép, xoá ---------- }

function CopyTree(const Src, Dst: string; OnProgress: TMoveProgress; var Done: Int64; Total: Int64;
  out Err: string): Boolean;
var
  sr: TSearchRec;
  s, d: string;
  fs, fd: TFileStream;
  {$IFDEF UNIX}
  st: Stat;
  lt: RawByteString;
  {$ENDIF}
begin
  Result := True;
  Err := '';
  if not ForceDirectories(Dst) then
  begin
    Err := Format(_('Không tạo được thư mục %s'), [Dst]);
    Exit(False);
  end;
  if FindFirst(IncludeTrailingPathDelimiter(Src) + '*', faAnyFile or faDirectory or faSymLink{%H-}, sr) = 0 then
  begin
    try
      repeat
        if (sr.Name = '.') or (sr.Name = '..') then
          Continue;
        s := IncludeTrailingPathDelimiter(Src) + sr.Name;
        d := IncludeTrailingPathDelimiter(Dst) + sr.Name;
        if IsLinkEntry(sr.Attr) then
        begin
          {$IFDEF UNIX}
          // chép nguyên liên kết (không đi theo)
          lt := fpReadLink(s);
          if (lt = '') or (fpSymlink(PChar(lt), PChar(d)) <> 0) then
          begin
            Err := Format(_('Không chép được liên kết %s'), [s]);
            Exit(False);
          end;
          {$ENDIF}
          Continue;
        end;
        if (sr.Attr and faDirectory) <> 0 then
        begin
          if not CopyTree(s, d, OnProgress, Done, Total, Err) then
            Exit(False);
          {$IFDEF UNIX}
          if fpStat(PChar(s), st) = 0 then
            fpChmod(PChar(d), st.st_mode and $FFF);
          {$ENDIF}
        end
        else
        begin
          try
            fs := TFileStream.Create(s, fmOpenRead or fmShareDenyNone);
            try
              fd := TFileStream.Create(d, fmCreate);
              try
                if fs.Size > 0 then
                  fd.CopyFrom(fs, 0);
              finally
                fd.Free;
              end;
            finally
              fs.Free;
            end;
            FileSetDate(d, sr.Time);
            {$IFDEF WINDOWS}
            FileSetAttr(d, sr.Attr and (faReadOnly or faHidden{%H-} or faSysFile{%H-} or faArchive));
            {$ELSE}
            if fpStat(PChar(s), st) = 0 then
              fpChmod(PChar(d), st.st_mode and $FFF);
            {$ENDIF}
          except
            on E: Exception do
            begin
              Err := s + ': ' + E.Message;
              Exit(False);
            end;
          end;
          Inc(Done, sr.Size);
          if Assigned(OnProgress) then
            OnProgress(s, Done, Total);
        end;
      until FindNext(sr) <> 0;
    finally
      SysUtils.FindClose(sr);
    end;
  end;
end;

function KillTreeDir(const Dir: string): Boolean;
var
  sr: TSearchRec;
  p: string;
begin
  if FindFirst(IncludeTrailingPathDelimiter(Dir) + '*', faAnyFile or faDirectory or faSymLink{%H-}, sr) = 0 then
  begin
    repeat
      if (sr.Name = '.') or (sr.Name = '..') then
        Continue;
      p := IncludeTrailingPathDelimiter(Dir) + sr.Name;
      if IsLinkEntry(sr.Attr) then
      begin
        // liên kết: chỉ gỡ liên kết, không đi vào và không đụng dữ liệu đích
        {$IFDEF WINDOWS}
        if (sr.Attr and faDirectory) <> 0 then
          SysUtils.RemoveDir(p)
        else
          SysUtils.DeleteFile(p);
        {$ELSE}
        fpUnlink(PChar(p));
        {$ENDIF}
      end
      else if (sr.Attr and faDirectory) <> 0 then
        KillTreeDir(p)
      else
      begin
        FileSetAttr(p, 0);
        SysUtils.DeleteFile(p);
      end;
    until FindNext(sr) <> 0;
    SysUtils.FindClose(sr);
  end;
  Result := SysUtils.RemoveDir(Dir);
end;

function MakeLink(const Link, Target: string; out Err: string): Boolean;
var
  o: string;
begin
  Err := '';
  o := '';
  {$IFDEF WINDOWS}
  Result := (RunCapture(EnvUtf8('COMSPEC'), ['/c', 'mklink', '/J', Link, Target], o, 30000) = 0) and
    DirectoryExists(Link);
  {$ELSE}
  Result := fpSymlink(PChar(Target), PChar(Link)) = 0;
  {$ENDIF}
  if not Result then
    Err := Trim(o);
end;

{ gỡ liên kết thư mục (không đụng dữ liệu đích) }
function RemoveLink(const Link: string): Boolean;
begin
  {$IFDEF WINDOWS}
  Result := SysUtils.RemoveDir(Link);
  {$ELSE}
  Result := fpUnlink(PChar(ExcludeTrailingPathDelimiter(Link))) = 0;
  {$ENDIF}
end;

procedure LogMove(const LogName, Action, Src, Dst: string; Bytes: Int64);
var
  sl: TStringList;
  fn: string;
begin
  fn := DataDir + LogName;
  sl := TStringList.Create;
  try
    try
      if FileExists(fn) then
        sl.LoadFromFile(fn);
      sl.Add(Src + #9 + Dst + #9 + FormatDateTime('yyyy-mm-dd hh:nn', Now) + #9 + IntToStr(Bytes) + #9 + Action);
      sl.SaveToFile(fn);
    except
      // nhật ký hỏng không chặn việc chính
    end;
  finally
    sl.Free;
  end;
end;

function RunningList(const Procs: array of string): string;
var
  a: TStringArray;
  i: Integer;
begin
  SetLength(a, Length(Procs));
  for i := 0 to High(Procs) do
    a[i] := Procs[i];
  Result := RunningOf(a);
end;

function UnderOrSame(const Child, Parent: string): Boolean;
var
  c, p: string;
begin
  c := IncludeTrailingPathDelimiter(ExpandFileName(Child));
  p := IncludeTrailingPathDelimiter(ExpandFileName(Parent));
  {$IFDEF WINDOWS}
  Result := SameText(Copy(c, 1, Length(p)), p);
  {$ELSE}
  Result := Copy(c, 1, Length(p)) = p;
  {$ENDIF}
end;

function RelocMove(const Src, Dst: string; const Procs: array of string; const AppLabel, LogName: string;
  OnProgress: TMoveProgress; out Err: string): Boolean;
var
  src0, dst0, old, t, run: string;
  b2, total, freeB, tot, done: Int64;
  f1, f2, links: Integer;
begin
  Result := False;
  Err := '';
  src0 := ExcludeTrailingPathDelimiter(ExpandFileName(Src));
  dst0 := ExcludeTrailingPathDelimiter(ExpandFileName(Dst));
  run := RunningList(Procs);
  if run <> '' then
  begin
    Err := Format(_('Hãy thoát hẳn %s (cả biểu tượng ở khay hệ thống) rồi thử lại – đang chạy: %s.'), [AppLabel, run]);
    Exit;
  end;
  if not DirectoryExists(src0) then
  begin
    Err := Format(_('Không thấy thư mục %s'), [src0]);
    Exit;
  end;
  if LinkTarget(src0, t) then
  begin
    Err := Format(_('Thư mục này đã được chuyển sang %s'), [t]);
    Exit;
  end;
  if UnderOrSame(dst0, src0) or UnderOrSame(src0, dst0) then
  begin
    Err := _('Thư mục đích không được nằm trong thư mục cần chuyển (và ngược lại).');
    Exit;
  end;
  if SameVolume(src0, dst0) then
  begin
    Err := _('Hãy chọn thư mục ở ổ đĩa khác ổ hiện tại.');
    Exit;
  end;
  if IsRemovableOrRemote(dst0) then
  begin
    Err := _('Ổ đích là ổ rời hoặc ổ mạng – ứng dụng sẽ lỗi khi ổ không có mặt. Hãy chọn ổ cứng gắn trong.');
    Exit;
  end;
  if DirectoryExists(dst0) or FileExists(dst0) then
  begin
    Err := Format(_('Đã có thư mục %s – chọn chỗ khác hoặc đổi tên thư mục đó.'), [dst0]);
    Exit;
  end;
  DirStatsEx(src0, total, f1, links);
  {$IFDEF WINDOWS}
  if links > 0 then
  begin
    Err := Format(_('Trong thư mục có %d liên kết (junction / symlink) – chép sẽ làm hỏng chúng nên tCleanKit không chuyển.'),
      [links]);
    Exit;
  end;
  {$ENDIF}
  if not ForceDirectories(ExtractFileDir(dst0)) then
  begin
    Err := Format(_('Không tạo được thư mục %s'), [ExtractFileDir(dst0)]);
    Exit;
  end;
  freeB := DiskFreeOf(ExtractFileDir(dst0), tot);
  if (freeB >= 0) and (freeB < total + SPARE) then
  begin
    Err := Format(_('Ổ đích còn trống %s, cần ít nhất %s.'), [HumanBytes(freeB), HumanBytes(total + SPARE)]);
    Exit;
  end;
  // 1. chép
  done := 0;
  if not CopyTree(src0, dst0, OnProgress, done, total, Err) then
  begin
    KillTreeDir(dst0);
    Exit;
  end;
  // 2. kiểm tra
  DirStats(dst0, b2, f2);
  if (total <> b2) or (f1 <> f2) then
  begin
    KillTreeDir(dst0);
    Err := Format(_('Bản chép không khớp (%d/%d tệp) – đã huỷ, dữ liệu cũ vẫn nguyên.'), [f2, f1]);
    Exit;
  end;
  // 3. đổi tên bản cũ → tạo liên kết → xoá bản cũ
  old := src0 + '.tck-old';
  if DirectoryExists(old) then
  begin
    KillTreeDir(dst0);
    Err := Format(_('Còn thư mục %s từ lần trước – kiểm tra rồi xoá nó trước.'), [old]);
    Exit;
  end;
  if not SysUtils.RenameFile(src0, old) then
  begin
    KillTreeDir(dst0);
    Err := Format(_('Thư mục đang bị khoá (%s hoặc phần mềm khác đang mở) – đã huỷ.'), [AppLabel]);
    Exit;
  end;
  if not MakeLink(src0, dst0, Err) then
  begin
    SysUtils.RenameFile(old, src0);
    KillTreeDir(dst0);
    if Err = '' then
      Err := _('Không tạo được liên kết thư mục – đã trả lại như cũ.');
    Exit;
  end;
  KillTreeDir(old);
  LogMove(LogName, 'move', src0, dst0, total);   {noi18n}
  Result := True;
end;

function RelocBack(const Src: string; const Procs: array of string; const AppLabel, LogName: string;
  OnProgress: TMoveProgress; out Err: string): Boolean;
var
  src0, t, tmp, run: string;
  total, done, freeB, tot, b2: Int64;
  f, f2: Integer;
begin
  Result := False;
  Err := '';
  src0 := ExcludeTrailingPathDelimiter(ExpandFileName(Src));
  run := RunningList(Procs);
  if run <> '' then
  begin
    Err := Format(_('Hãy thoát hẳn %s (cả biểu tượng ở khay hệ thống) rồi thử lại – đang chạy: %s.'), [AppLabel, run]);
    Exit;
  end;
  if not LinkTarget(src0, t) or (t = '') or not DirectoryExists(t) then
  begin
    Err := _('Thư mục này chưa được chuyển.');
    Exit;
  end;
  DirStats(t, total, f);
  freeB := DiskFreeOf(ExtractFileDir(src0), tot);
  if (freeB >= 0) and (freeB < total + SPARE) then
  begin
    Err := Format(_('Ổ gốc còn trống %s, cần ít nhất %s.'), [HumanBytes(freeB), HumanBytes(total + SPARE)]);
    Exit;
  end;
  tmp := src0 + '.tck-back';
  if DirectoryExists(tmp) then
    KillTreeDir(tmp);   // bản chép dở của lần trước
  done := 0;
  if not CopyTree(t, tmp, OnProgress, done, total, Err) then
  begin
    KillTreeDir(tmp);
    Exit;
  end;
  DirStats(tmp, b2, f2);
  if (b2 <> total) or (f2 <> f) then
  begin
    KillTreeDir(tmp);
    Err := Format(_('Bản chép không khớp (%d/%d tệp) – đã huỷ, dữ liệu vẫn ở %s.'), [f2, f, t]);
    Exit;
  end;
  // bỏ liên kết (chỉ xoá liên kết, không đụng dữ liệu đích)
  if not RemoveLink(src0) then
  begin
    KillTreeDir(tmp);
    Err := _('Không gỡ được liên kết thư mục.');
    Exit;
  end;
  if not SysUtils.RenameFile(tmp, src0) then
  begin
    MakeLink(src0, t, Err);
    Err := _('Không đổi tên được – đã giữ nguyên liên kết.');
    Exit;
  end;
  KillTreeDir(t);
  SysUtils.RemoveDir(ExtractFileDir(t));   // thư mục <Folder> ở ổ đích, nếu đã trống
  LogMove(LogName, 'back', src0, t, total);   {noi18n}
  Result := True;
end;

end.
