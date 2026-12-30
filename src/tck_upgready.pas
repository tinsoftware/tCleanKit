unit tck_upgready;

{ Sẵn sàng cập nhật hệ điều hành lớn (Windows feature update, nâng bản phân phối Linux, macOS) – CHỈ ĐỌC, không xoá gì.
  Mỗi mục là một kiểm tra: chỗ trống ổ hệ thống, máy đang chờ khởi động lại, Windows.old, bộ đệm Windows Update / Delivery
  Optimization, thư mục tạm, /boot (Linux). Đo cỡ thư mục có giới hạn (~5 giây hoặc 200 000 mục mỗi thư mục) – vượt thì
  báo "≥ x". Không đi theo symlink / junction. Rules = id quy tắc dọn (data/rules.json) giải phóng được chỗ cho mục đó.
  Lời khuyên trung thực, chỉ tới công cụ chính thức (Disk Cleanup, Cài đặt › Hệ thống › Lưu trữ, `sudo apt autoremove`,
  Software Update). Không phụ thuộc LCL. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TReadyState = (rsOk, rsWarn, rsFail, rsInfo);
  TReadyCheck = record
    Id: string;          // 'free', 'reboot', 'winold', 'updcache', 'docache', 'temp', 'boot' …
    State: TReadyState;
    Title, Detail: string;   // already translated with _()
    Bytes: Int64;            // related size, -1 = unknown / not applicable
    Rules: string;           // comma-separated rule ids that can free space for this item ('' = none)
  end;
  TReadyChecks = array of TReadyCheck;

{ NeedGB = free space recommended on the system drive before a big OS update }
function UpgradeReadyChecks(NeedGB: Integer = 20): TReadyChecks;
{ all rule ids (comma-separated) worth scanning to make room for an OS update on this OS – only ids that exist in data/rules.json }
function UpgradeReadyRules: string;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  {$IFDEF UNIX}BaseUnix, Unix,{$ENDIF}
  tck_sys, tck_i18n, tck_procs, tck_rules;

const
  GB = Int64(1024) * 1024 * 1024;
  MB = Int64(1024) * 1024;
  WALK_MS = 5000;
  WALK_MAX = 200000;

{ DiskFreeOf('/') của tck_sys bỏ dấu "/" cuối thành '' → không đọc được gốc; Unix đọc thẳng fpStatFS }
function FreeOf(const Dir: string; out Total: Int64): Int64;
{$IFDEF UNIX}
var
  st: TStatFs;
{$ENDIF}
begin
  {$IFDEF UNIX}
  if Dir = '/' then
  begin
    Total := 0;
    Result := -1;
    if fpStatFS(PChar('/'), @st) = 0 then
    begin
      Result := Int64(st.bavail) * Int64(st.bsize);
      Total := Int64(st.blocks) * Int64(st.bsize);
    end;
    Exit;
  end;
  {$ENDIF}
  Result := DiskFreeOf(Dir, Total);
end;

{ ---------- đo cỡ thư mục có giới hạn ---------- }

type
  TWalk = record
    Start: QWord;
    Count: Integer;
    Capped: Boolean;
    Denied: Boolean;     // không liệt kê được thư mục gốc (thiếu quyền)
  end;

procedure WalkDir(const Dir: string; var W: TWalk; var Bytes: Int64; IsRoot: Boolean);
var
  sr: TSearchRec;
  d: string;
  isLink: Boolean;
begin
  if W.Capped then
    Exit;
  d := IncludeTrailingPathDelimiter(Dir);
  if FindFirst(d + '*', faAnyFile or faSymLink{%H-}, sr) <> 0 then
  begin
    if IsRoot then
      W.Denied := True;
    Exit;
  end;
  try
    repeat
      if (sr.Name = '.') or (sr.Name = '..') then
        Continue;
      Inc(W.Count);
      if (W.Count > WALK_MAX) or ((W.Count and 255 = 0) and (GetTickCount64 - W.Start > WALK_MS)) then
      begin
        W.Capped := True;
        Exit;
      end;
      {$IFDEF WINDOWS}
      // tệp reparse (nén WOF, OneDrive) là tệp thường – chỉ thư mục reparse mới là liên kết / junction
      isLink := ((sr.Attr and faSymLink{%H-}) <> 0) and ((sr.Attr and faDirectory) <> 0);
      {$ELSE}
      isLink := (sr.Attr and faSymLink{%H-}) <> 0;
      {$ENDIF}
      if isLink then
        Continue;
      if (sr.Attr and faDirectory) <> 0 then
        WalkDir(d + sr.Name, W, Bytes, False)
      else
        Inc(Bytes, sr.Size);
    until W.Capped or (FindNext(sr) <> 0);
  finally
    SysUtils.FindClose(sr);
  end;
end;

{ Bytes = cỡ đo được; Capped = dừng sớm (cỡ thật ≥ Bytes); False nếu thư mục không có }
function CappedSize(const Dir: string; out Bytes: Int64; out Capped, Denied: Boolean): Boolean;
var
  w: TWalk;
begin
  Bytes := 0;
  Capped := False;
  Denied := False;
  Result := (Dir <> '') and DirectoryExists(Dir);
  if not Result then
    Exit;
  w.Start := GetTickCount64;
  w.Count := 0;
  w.Capped := False;
  w.Denied := False;
  WalkDir(Dir, w, Bytes, True);
  Capped := w.Capped;
  Denied := w.Denied;
end;

function SizeText(Bytes: Int64; Capped: Boolean): string;
begin
  if Capped then
    Result := '≥ ' + HumanBytes(Bytes)   {noi18n}
  else
    Result := HumanBytes(Bytes);
end;

{ ---------- dựng kết quả ---------- }

procedure Add(var A: TReadyChecks; const Id: string; St: TReadyState; const Title, Detail: string;
  Bytes: Int64; const Rules: string);
var
  c: TReadyCheck;
begin
  c.Id := Id;
  c.State := St;
  c.Title := Title;
  c.Detail := Detail;
  c.Bytes := Bytes;
  c.Rules := Rules;
  SetLength(A, Length(A) + 1);
  A[High(A)] := c;
end;

{ mục "thư mục chiếm chỗ": Info nếu có, Ok nếu trống / không có }
procedure AddDirCheck(var A: TReadyChecks; const Id, Title, Dir, Rules, Hint: string);
var
  b: Int64;
  capped, denied: Boolean;
begin
  if not CappedSize(Dir, b, capped, denied) then
    Exit;
  if denied then
    Add(A, Id, rsInfo, Title, Format(_('Không đọc được %s (cần quyền quản trị). %s'), [Dir, Hint]), -1, Rules)
  else if b < 50 * MB then
    Add(A, Id, rsOk, Title, Format(_('%s – không đáng kể.'), [SizeText(b, capped)]), b, Rules)
  else
    Add(A, Id, rsInfo, Title, Format(_('Đang chiếm %s. %s'), [SizeText(b, capped), Hint]), b, Rules);
end;

procedure AddFree(var A: TReadyChecks; const Root: string; FailBelow, WarnBelow: Int64; const Hint: string);
var
  f, t: Int64;
  st: TReadyState;
begin
  f := FreeOf(Root, t);
  if (f < 0) or (t <= 0) then
  begin
    Add(A, 'free', rsInfo, Format(_('Chỗ trống ổ hệ thống (%s)'), [Root]),
      _('Không đọc được dung lượng ổ đĩa.'), -1, '');
    Exit;
  end;
  if f < FailBelow then
    st := rsFail
  else if f < WarnBelow then
    st := rsWarn
  else
    st := rsOk;
  if st = rsOk then
    Add(A, 'free', st, Format(_('Chỗ trống ổ hệ thống (%s)'), [Root]),
      Format(_('Còn trống %s / %s – đủ cho bản cập nhật lớn (nên có từ %s).'),
        [HumanBytes(f), HumanBytes(t), HumanBytes(FailBelow)]), f, '')
  else
    Add(A, 'free', st, Format(_('Chỗ trống ổ hệ thống (%s)'), [Root]),
      Format(_('Còn trống %s / %s; nên có từ %s trước khi cập nhật lớn. %s'),
        [HumanBytes(f), HumanBytes(t), HumanBytes(FailBelow), Hint]), f, UpgradeReadyRules);
end;

procedure AddReboot(var A: TReadyChecks);
var
  why: string;
begin
  if RebootPending(why) then
    Add(A, 'reboot', rsWarn, _('Đang chờ khởi động lại'),
      Format(_('Có bản cập nhật đang chờ khởi động lại (%s). Hãy khởi động lại máy trước khi cài bản cập nhật lớn.'), [why]),
      -1, '')
  else
    Add(A, 'reboot', rsOk, _('Đang chờ khởi động lại'), _('Không có bản cập nhật nào đang chờ khởi động lại.'), -1, '');
end;

{$IFDEF UNIX}
function SameMount(const A, B: string): Boolean;
var
  sa, sb: Stat;
begin
  Result := True;
  if (fpStat(PChar(A), sa) = 0) and (fpStat(PChar(B), sb) = 0) then
    Result := sa.st_dev = sb.st_dev;
end;
{$ENDIF}

function UpgradeReadyChecks(NeedGB: Integer): TReadyChecks;
var
  need: Int64;   // khối var không được rỗng (macOS không có biến riêng)
  {$IFDEF WINDOWS}
  sysd, win, p: string;
  {$ENDIF}
  {$IF not defined(WINDOWS) and not defined(DARWIN)}
  f, t: Int64;
  {$ENDIF}
begin
  Result := nil;
  if NeedGB < 1 then
    NeedGB := 1;
  need := Int64(NeedGB) * 1024 * 1024 * 1024;
  if need < 0 then
    Exit;
  {$IF defined(WINDOWS)}
  sysd := EnvUtf8('SystemDrive');
  if sysd = '' then
    sysd := 'C:';   {noi18n}
  win := EnvUtf8('WINDIR');
  if win = '' then
    win := sysd + '\Windows';   {noi18n}
  AddFree(Result, sysd + '\', NeedGB * GB, (NeedGB + 10) * GB,
    _('Dọn bằng tCleanKit hoặc công cụ chính thức: Disk Cleanup, Cài đặt › Hệ thống › Lưu trữ.'));
  AddReboot(Result);
  AddDirCheck(Result, 'winold', _('Windows.old (bản Windows trước)'), sysd + '\Windows.old',   {noi18n}
    'win.old', _('Dùng để quay lại bản Windows trước; bản cập nhật lớn sẽ tạo thư mục mới. Chỉ xoá khi không cần quay lại.'));
  AddDirCheck(Result, 'updcache', _('Bộ đệm Windows Update'), win + '\SoftwareDistribution\Download',   {noi18n}
    'win.update', _('Tệp tải về của Windows Update – Windows tự tải lại khi cần.'));
  p := win + '\ServiceProfiles\NetworkService\AppData\Local\Microsoft\Windows\DeliveryOptimization\Cache';   {noi18n}
  if not DirectoryExists(p) then
    p := win + '\SoftwareDistribution\DeliveryOptimization';   {noi18n}
  AddDirCheck(Result, 'docache', _('Bộ đệm Delivery Optimization'), p,
    'win.do', _('Bản cập nhật chia sẻ giữa các máy – xoá an toàn, Windows tự tạo lại.'));
  AddDirCheck(Result, 'temp', _('Thư mục tạm'), EnvUtf8('TEMP'),
    'win.temp', _('Tệp tạm của ứng dụng – đóng ứng dụng trước khi dọn.'));
  {$ELSEIF defined(DARWIN)}
  AddFree(Result, '/', 25 * GB, 25 * GB,
    _('Dọn bằng tCleanKit hoặc Cài đặt hệ thống › Cài đặt chung › Dung lượng; cập nhật qua Software Update.'));
  if (Length(Result) > 0) and (Result[High(Result)].State = rsOk) then
    Result[High(Result)].State := rsInfo;
  AddReboot(Result);
  {$ELSE}
  AddFree(Result, '/', 5 * GB, 10 * GB,
    _('Dọn bằng tCleanKit hoặc lệnh chính thức: `sudo apt autoremove`, `sudo apt clean`, `journalctl --vacuum-time=14d`.'));
  AddReboot(Result);
  if DirectoryExists('/boot') and not SameMount('/boot', '/') then
  begin
    f := DiskFreeOf('/boot', t);
    if (f >= 0) and (t > 0) then
    begin
      if f < 300 * MB then
        Add(Result, 'boot', rsWarn, _('Phân vùng /boot'),
          Format(_('/boot chỉ còn %s / %s – có thể không đủ cho nhân (kernel) mới. Gỡ nhân cũ bằng `sudo apt autoremove`.'),
            [HumanBytes(f), HumanBytes(t)]), f, '')
      else
        Add(Result, 'boot', rsOk, _('Phân vùng /boot'),
          Format(_('/boot còn %s / %s.'), [HumanBytes(f), HumanBytes(t)]), f, '');
    end;
  end;
  {$ENDIF}
end;

function UpgradeReadyRules: string;
const
  {$IF defined(WINDOWS)}
  IDS: array[0..9] of string = ('win.temp', 'win.wintemp', 'win.update', 'win.do', 'win.dumps', 'win.wer',   {noi18n}
    'win.logs', 'win.recycle', 'win.component', 'win.old');   {noi18n}
  {$ELSEIF defined(DARWIN)}
  IDS: array[0..1] of string = ('mac.caches', 'mac.logs');   {noi18n}
  {$ELSE}
  IDS: array[0..3] of string = ('lin.apt', 'lin.journal', 'lin.oldlogs', 'lin.trash');   {noi18n}
  {$ENDIF}
var
  id: string;
  k: Integer;
begin
  Result := '';
  if Length(Rules) = 0 then
    LoadRules;
  for id in IDS do
  begin
    k := RuleIndex(id);
    if (k < 0) or not RuleForThisOs(Rules[k]) then
      Continue;
    if Result <> '' then
      Result := Result + ',';
    Result := Result + id;
  end;
end;

end.
