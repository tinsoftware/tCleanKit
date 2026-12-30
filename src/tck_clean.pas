{ tCleanKit – dọn theo kết quả quét (tck_scan): xoá hẳn / cách ly / Thùng rác theo cách dọn (tck_model.CM_*), chạy lệnh
  dọn (DISM, journalctl, pnpm, docker), làm rỗng Thùng rác. Mỗi lần dọn có mã (NewRunId), nhật ký CSV
  (DataDir/clean-log/<mã>.csv) và – nếu có cách ly – bảng kê (<kho cách ly>/<mã>/manifest.tsv) để hoàn tác.
  Tệp đang bị khoá / không có quyền: bỏ qua, ghi nhật ký. Không đụng thư mục gốc của quy tắc (chỉ xoá thư mục con rỗng).
  Không phụ thuộc LCL. }
unit tck_clean;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, SyncObjs, tck_rules, tck_scan, tck_model;

type
  TCleanJob = class
  private
    FCs: SyncObjs.TCriticalSection;
    FCancel: Boolean;
    FCur: string;
    FDoneBytes, FTotalBytes: Int64;
    FDoneFiles: Int64;
    FLog: TStringList;
    FManifest: TStringList;
    FManFs: TFileStream;   // manifest.tsv ghi dần từng dòng – app tắt đột ngột giữa chừng vẫn hoàn tác được
    FQDir: string;
    FNoSpace: Boolean;        // có tệp không cách ly được vì ổ chứa kho chung không đủ chỗ
    FVolStore: TStringList;   // gốc ổ → kho cách ly trên chính ổ đó ('' = dùng kho chung DataDir/quarantine)
    FDataVol: string;
    FCmds: Integer;
    procedure Log(const Action, RuleId, Path: string; Size: Int64; const Res: string);
    function StoreFor(const P: string): string;
    procedure DropEmptyStores;
    function Quarantine(const P: string; Sz: Int64; const RuleId: string; Safe: Boolean = False): Boolean;
    function Recycle(const P: string): Boolean;
    procedure RemoveEmptyDirs(const Dir: string; IsBase: Boolean);
    procedure CleanFiles(R: TRuleResult; Mode: Integer);
    procedure CleanCommand(R: TRuleResult);
    procedure CleanDocker(R: TRuleResult);
    procedure CleanRecycleBin(R: TRuleResult);
  public
    Run: TRunInfo;
    Errors: TStringList;      // tệp / lệnh không dọn được (để hiện)
    constructor Create(const Source: string);
    destructor Destroy; override;
    { dọn các kết quả có Selected = True; Mode = -1 → theo Store.Settings.CleanMode }
    procedure Execute(const Results: TRuleResults; Mode: Integer = -1);
    procedure Cancel;
    procedure Progress(out Cur: string; out DoneBytes, TotalBytes, DoneFiles: Int64);
  end;

  TCleanThread = class(TThread)
  private
    FResults: TRuleResults;
    FMode: Integer;
  protected
    procedure Execute; override;
  public
    Job: TCleanJob;
    Done: Boolean;
    constructor Create(const Results: TRuleResults; const Source: string; Mode: Integer = -1);
    destructor Destroy; override;
  end;

{ thư mục cách ly chung (DataDir/quarantine) }
function QuarantineRoot: string;
{ hoàn tác một lần dọn: trả lại các tệp đang cách ly về chỗ cũ; Restored/Failed đếm tệp }
function UndoRun(const RunId: string; out Restored, Failed: Integer): Boolean;
{ xả cách ly của một lần dọn (xoá hẳn) }
function PurgeRun(const RunId: string): Int64;
{ xả mọi lần dọn đã quá Store.Settings.QuarantineDays ngày; trả số byte giải phóng }
{ lần dọn bị ngắt giữa chừng → thêm vào lịch sử (để hoàn tác được); PurgeExpired tự gọi }
procedure RecoverInterruptedRuns;
function PurgeExpired: Int64;
{ dung lượng đang cách ly }
function QuarantineBytes: Int64;
{ hành động sẽ làm với tệp của quy tắc theo cách dọn: 'delete' | 'quarantine' | 'recycle' }
function ActionFor(const R: TRule; Mode: Integer): string;
function ActionName(const A: string): string;
{ dùng chung với tck_restore (trả từng tệp) }
function KillDir(const Dir: string): Boolean;
function MoveByCopy(const Src, Dst: string): Boolean;
function RunIdDate(const Id: string; out D: TDateTime): Boolean;
{ kho cách ly vừa đổi (trả / xả một phần) – QuarantineBytes tính lại }
procedure QuarantineChanged;
{ tên tệp trong kho cách ly hợp lệ (cột 1 của manifest.tsv): chỉ là tên, không thư mục / '..' / ổ – bảng kê bị sửa không chuyển được tệp ngoài kho }
function SafeQName(const Q: string): Boolean;
{ khoá kho cách ly giữa các tiến trình – mọi chỗ đọc-sửa-ghi manifest.tsv (hoàn tác, trả từng tệp, xả) }
function QuarLock: PtrInt;
procedure QuarUnlock(H: PtrInt);
var
  { thao tác cách ly gần nhất không làm vì tiến trình khác đang giữ kho (chờ 10 giây không được) }
  QuarBusy: Boolean = False;
  { lần xả gần nhất bỏ qua lần dọn có kho trên ổ đang không cắm / không truy cập được }
  QuarOffline: Integer = 0;
{ đường dẫn tệp đã cách ly theo một dòng manifest.tsv (cột 1 tên, cột 6 kho trên ổ khác nếu có) – '' nếu dòng không hợp lệ }
function QFileOf(const RunId: string; const Parts: TStringArray): string;
{ các kho trên ổ khác của một lần dọn (cột 6 của manifest.tsv) · gỡ một kho (và .tck-quarantine nếu đã rỗng) }
function VolStoresOf(const RunId: string): TStringArray;
procedure KillVolStore(const D: string);
{ kho cách ly trên ổ chứa tệp (<gốc ổ>/.tck-quarantine/<lần dọn>): dọn ổ D: không chép rác sang ổ C: }
const
  VOL_QDIR = '.tck-quarantine';   {noi18n}

implementation

uses
  {$IFDEF WINDOWS}Windows, ShellApi,{$ENDIF}
  {$IFDEF UNIX}BaseUnix, Unix,{$ENDIF}
  StrUtils, Math, DateUtils, tck_sys, tck_i18n, tck_policy;

var
  GQBytes: Int64 = -1;   // QuarantineBytes nhớ tạm; -1 = cần tính lại
  GQAt: TDateTime = 0;

function QuarantineRoot: string;
begin
  Result := DataDir + 'quarantine' + PathDelim;
end;

procedure QuarantineChanged;
begin
  GQBytes := -1;
end;

function SafeQName(const Q: string): Boolean;
begin
  Result := (Q <> '') and (Q <> '.') and (Q <> '..') and (Pos('/', Q) = 0) and (Pos('\', Q) = 0) and (Pos(':', Q) = 0) and
    (Q = ExtractFileName(Q));
end;

function QuarLock: PtrInt;
begin
  Result := DataFileLock('quarantine');   {noi18n}
end;

procedure QuarUnlock(H: PtrInt);
begin
  DataFileUnlock(H);
end;

function LogDir: string;
begin
  Result := DataDir + 'clean-log' + PathDelim;
  ForceDirectories(Result);
end;

function ActionFor(const R: TRule; Mode: Integer): string;
begin
  if R.Kind in [rkCommand, rkDocker] then
    Exit('command');
  if R.Kind = rkRecycleBin then
    // Windows: làm rỗng Thùng rác bằng API · Linux / macOS: xoá hẳn từng tệp trong Thùng rác
    Exit({$IFDEF WINDOWS}'command'{$ELSE}'delete'{$ENDIF});
  case Mode of
    CM_QUARANTINE: Result := 'quarantine';
    CM_RECYCLE: Result := 'recycle';
    CM_DELETE: Result := 'delete';
  else
    // mục An toàn: xoá hẳn – trừ khi bật "Giữ cả mục An toàn trong cách ly 1 ngày" (SafeKeepDay)
    if (R.Risk = 0) and not Store.Settings.SafeKeepDay then
      Result := 'delete'
    else
      Result := 'quarantine';
  end;
end;

function ActionName(const A: string): string;
begin
  if A = 'delete' then
    Result := _('Xoá hẳn')
  else if A = 'quarantine' then
    Result := _('Cách ly')
  else if A = 'recycle' then
    Result := _('Vào Thùng rác')
  else if A = 'command' then
    Result := _('Chạy lệnh dọn')
  else
    Result := A;
end;

function CsvQ(const S: string): string;
begin
  Result := '"' + StringReplace(S, '"', '""', [rfReplaceAll]) + '"';
end;

{ ---------- TCleanJob ---------- }

constructor TCleanJob.Create(const Source: string);
begin
  FCs := SyncObjs.TCriticalSection.Create;
  FLog := TStringList.Create;
  FManifest := TStringList.Create;
  Errors := TStringList.Create;
  Run := Default(TRunInfo);
  Run.Id := NewRunId;
  Run.At := Now;
  Run.Source := Source;
  FLog.Add('time,action,rule,path,size,result');   {noi18n}
end;

destructor TCleanJob.Destroy;
begin
  FLog.Free;
  FVolStore.Free;
  FreeAndNil(FManFs);
  FManifest.Free;
  Errors.Free;
  FCs.Free;
  inherited Destroy;
end;

procedure TCleanJob.Cancel;
begin
  FCancel := True;
end;

procedure TCleanJob.Progress(out Cur: string; out DoneBytes, TotalBytes, DoneFiles: Int64);
begin
  FCs.Enter;
  try
    Cur := FCur;
    DoneBytes := FDoneBytes;
    TotalBytes := FTotalBytes;
    DoneFiles := FDoneFiles;
  finally
    FCs.Leave;
  end;
end;

procedure TCleanJob.Log(const Action, RuleId, Path: string; Size: Int64; const Res: string);
begin
  FLog.Add(FormatDateTime('hh:nn:ss', Now) + ',' + Action + ',' + RuleId + ',' + CsvQ(Path) + ',' + IntToStr(Size) +
    ',' + CsvQ(Res));
end;

{ tên lưu trong kho cách ly: số thứ tự + tên gốc (tránh trùng, tránh đường dẫn dài) }

{ ---------- kho cách ly theo ổ ---------- }

function IsLinkPath(const P: string): Boolean; forward;

{$IFDEF WINDOWS}
function GetVolumePathNameW(lpszFileName: PWideChar; lpszVolumePathName: PWideChar; cchBufferLength: DWORD): BOOL; stdcall;
  external 'kernel32.dll';
{$ENDIF}

{ gốc ổ / điểm gắn chứa P }
function VolumeRootOf(const P: string): string;
{$IFDEF WINDOWS}
var
  buf: array[0..MAX_PATH] of WideChar;
begin
  if GetVolumePathNameW(PWideChar(UnicodeString(ExpandFileName(P))), @buf[0], MAX_PATH) then
    Result := IncludeTrailingPathDelimiter(string(UnicodeString(PWideChar(@buf[0]))))
  else
    Result := IncludeTrailingPathDelimiter(ExtractFileDrive(ExpandFileName(P)));
end;
{$ELSE}
var
  d, up: string;
  st, su: Stat;
begin
  d := ExcludeTrailingPathDelimiter(ExpandFileName(P));
  while (d <> '') and (fpStat(PChar(d), st) <> 0) do
    d := ExcludeTrailingPathDelimiter(ExtractFileDir(d));
  if d = '' then
    Exit('/');
  // đi lên khi thư mục cha cùng thiết bị (st_dev); thư mục cha của "/x" là "/" (ExtractFileDir cho '' → coi là '/')
  repeat
    up := ExcludeTrailingPathDelimiter(ExtractFileDir(d));
    if up = '' then
      up := '/';
    if (up = d) or (fpStat(PChar(up), su) <> 0) or (su.st_dev <> st.st_dev) then
      Break;
    d := up;
  until d = '/';
  Result := IncludeTrailingPathDelimiter(d);
end;
{$ENDIF}

{ ổ tạm trong RAM (tmpfs) – mất khi khởi động lại, không dùng làm kho cách ly }
function IsRamFs(const Dir: string): Boolean;
{$IFDEF LINUX}
var
  sf: TStatFS;
begin
  Result := (fpStatFS(PChar(Dir), @sf) = 0) and ((sf.fstype = $01021994) or (sf.fstype = $858458F6));   // TMPFS · RAMFS
end;
{$ELSE}
{$IFDEF WINDOWS}
begin
  Result := GetDriveTypeW(PWideChar(UnicodeString(IncludeTrailingPathDelimiter(Dir)))) = DRIVE_RAMDISK;   // ImDisk / ổ RAM
end;
{$ELSE}
begin
  Result := False;
end;
{$ENDIF}
{$ENDIF}

{ gốc ổ không an toàn làm kho: Unix – thư mục ai cũng ghi được hoặc có sticky bit (/tmp, /var/tmp trên phân vùng riêng) }
function UnsafeStoreRoot(const Root: string): Boolean;
{$IFDEF UNIX}
var
  st: Stat;
begin
  Result := (fpStat(PChar(ExcludeTrailingPathDelimiter(Root) + IfThen(Root = '/', '/', '')), st) <> 0) or
    ((st.st_mode and (S_IWOTH or S_ISVTX)) <> 0);
end;
{$ELSE}
begin
  Result := False;
end;
{$ENDIF}

{ cùng một ổ với DataDir: Unix so st_dev (không so chuỗi gốc), Windows so gốc ổ }
function SameVolumeAs(const A, B: string): Boolean;
{$IFDEF UNIX}
var
  sa, sb: Stat;
  x, y: string;
begin
  x := ExcludeTrailingPathDelimiter(A);
  y := ExcludeTrailingPathDelimiter(B);
  while (x <> '') and (fpStat(PChar(x), sa) <> 0) do
    x := ExcludeTrailingPathDelimiter(ExtractFileDir(x));
  while (y <> '') and (fpStat(PChar(y), sb) <> 0) do
    y := ExcludeTrailingPathDelimiter(ExtractFileDir(y));
  Result := (x <> '') and (y <> '') and (sa.st_dev = sb.st_dev);
end;
{$ELSE}
begin
  Result := SameText(VolumeRootOf(A), VolumeRootOf(B));
end;
{$ENDIF}

{ kho chỉ người dùng hiện tại đọc / ghi được – người dùng khác trên cùng ổ không xem / tráo được tệp đã cách ly }
function ProtectStore(const D: string): Boolean;
{$IFDEF WINDOWS}
var
  o: string;
begin
  // icacls (công cụ có sẵn của Windows): bỏ kế thừa quyền từ gốc ổ, chỉ tài khoản này + SYSTEM + Administrators
  Result := RunCapture('icacls', [ExcludeTrailingPathDelimiter(D), '/inheritance:r', '/grant:r',
    SysUtils.GetEnvironmentVariable('USERDOMAIN') + '\' + SysUtils.GetEnvironmentVariable('USERNAME') + ':(OI)(CI)F',
    '*S-1-5-18:(OI)(CI)F', '*S-1-5-32-544:(OI)(CI)F'], o, 15000) = 0;   {noi18n}
end;
{$ELSE}
begin
  Result := fpChmod(PChar(ExcludeTrailingPathDelimiter(D)), &700) = 0;
end;
{$ENDIF}

{ cột 6 hợp lệ: đúng dạng <…>/.tck-quarantine/<lần dọn>, không '..', không phải liên kết }
function ValidVolStore(const D, RunId: string): Boolean;
var
  x: string;
begin
  x := ExcludeTrailingPathDelimiter(D);
  // đường dẫn tuyệt đối, đúng <gốc ổ của chính nó>/.tck-quarantine/<lần dọn> – bảng kê bị sửa không trỏ được tới thư mục khác
  Result := (x <> '') and (Pos('..', x) = 0) and (x = ExpandFileName(x)) and (ExtractFileName(x) = RunId) and
    (ExtractFileName(ExtractFileDir(x)) = VOL_QDIR) and
    // ổ còn cắm: kho phải nằm ngay gốc ổ; ổ đang vắng (USB rút, ổ mạng mất) chỉ kiểm hình dạng – để lần xả sau còn nhận ra
    (not DirectoryExists(x) or (IncludeTrailingPathDelimiter(ExtractFileDir(x)) = VolumeRootOf(x) + VOL_QDIR + PathDelim)) and
    not IsLinkPath(x) and not IsLinkPath(ExtractFileDir(x));
end;

function QFileOf(const RunId: string; const Parts: TStringArray): string;
begin
  Result := '';
  if (Length(Parts) < 2) or not SafeQName(Parts[0]) then
    Exit;
  if (Length(Parts) >= 6) and (Parts[5] <> '') then
  begin
    if ValidVolStore(Parts[5], RunId) then
      Result := IncludeTrailingPathDelimiter(Parts[5]) + Parts[0];
  end
  else
    Result := QuarantineRoot + RunId + PathDelim + Parts[0];
end;

{ các kho trên ổ khác của một lần dọn (đọc từ manifest.tsv) }
function VolStoresOf(const RunId: string): TStringArray;
var
  sl, seen: TStringList;
  ln: string;
  parts: TStringArray;
begin
  Result := nil;
  if not FileExists(QuarantineRoot + RunId + PathDelim + 'manifest.tsv') then
    Exit;
  sl := TStringList.Create;
  seen := TStringList.Create;
  try
    try
      sl.LoadFromFile(QuarantineRoot + RunId + PathDelim + 'manifest.tsv');
    except
      Exit;
    end;
    for ln in sl do
    begin
      parts := ln.Split([#9]);
      if (Length(parts) >= 6) and (parts[5] <> '') and ValidVolStore(parts[5], RunId) and (seen.IndexOf(parts[5]) < 0) then
      begin
        seen.Add(parts[5]);
        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := parts[5];
      end;
    end;
  finally
    sl.Free;
    seen.Free;
  end;
end;

{ gỡ kho trên ổ khác (và thư mục .tck-quarantine nếu đã rỗng) }
procedure KillVolStore(const D: string);
begin
  KillDir(ExcludeTrailingPathDelimiter(D));
  SysUtils.RemoveDir(ExtractFileDir(ExcludeTrailingPathDelimiter(D)));
end;

function TCleanJob.StoreFor(const P: string): string;
var
  vr, d, q: string;
  k: Integer;
  fresh: Boolean;
begin
  Result := '';
  if SameVolumeAs(ExtractFileDir(P), DataDir) then
    Exit;   // cùng ổ với kho chung: đổi tên tức thì
  vr := VolumeRootOf(ExtractFileDir(P));
  if FVolStore = nil then
    FVolStore := TStringList.Create;
  k := FVolStore.IndexOfName(vr);
  if k >= 0 then
    Exit(FVolStore.ValueFromIndex[k]);
  // <gốc ổ>/.tck-quarantine/<lần dọn>/ – chỉ khi: không phải ổ RAM, gốc không phải thư mục ai cũng ghi (/tmp), .tck-quarantine
  // không phải liên kết, thư mục lần dọn MỚI tạo (không dùng thư mục người khác dựng sẵn), đặt được quyền chỉ chủ sở hữu
  q := vr + VOL_QDIR;
  d := q + PathDelim + Run.Id + PathDelim;
  fresh := not DirectoryExists(d);
  if IsRamFs(vr) or UnsafeStoreRoot(vr) or not fresh or (DirectoryExists(q) and IsLinkPath(q)) or not ForceDirectories(d) or
    IsLinkPath(q) or not ProtectStore(d) then
  begin
    if fresh and DirectoryExists(d) then
    begin
      SysUtils.RemoveDir(ExcludeTrailingPathDelimiter(d));
      SysUtils.RemoveDir(q);
    end;
    d := '';
  end
  {$IFDEF WINDOWS}
  else
    FileSetAttr(q, faHidden or faDirectory)
  {$ENDIF};
  FVolStore.Add(vr + '=' + d);
  Result := d;
end;

{ cuối lần dọn: kho trên ổ không có tệp nào (tệp đều không chuyển được) → gỡ, không để thư mục ẩn rỗng }
procedure TCleanJob.DropEmptyStores;
var
  k: Integer;
  d: string;
begin
  if FVolStore = nil then
    Exit;
  for k := 0 to FVolStore.Count - 1 do
  begin
    d := FVolStore.ValueFromIndex[k];
    if (d <> '') and SysUtils.RemoveDir(ExcludeTrailingPathDelimiter(d)) then
      SysUtils.RemoveDir(ExtractFileDir(ExcludeTrailingPathDelimiter(d)));
  end;
end;

function TCleanJob.Quarantine(const P: string; Sz: Int64; const RuleId: string; Safe: Boolean): Boolean;
var
  dst, ln, vs: string;
  fs, fd: TFileStream;
  tot: Int64;
begin
  Result := False;
  if FQDir = '' then
  begin
    FQDir := QuarantineRoot + Run.Id + PathDelim;
    ForceDirectories(FQDir);
  end;
  // tệp ở ổ khác: cách ly ngay trên ổ đó (đổi tên tức thì) – không chép rác sang ổ hệ thống
  vs := StoreFor(P);
  if vs <> '' then
    dst := vs + IntToStr(FManifest.Count + 1) + '_' + SafeFileName(ExtractFileName(P), 80)
  else
    dst := FQDir + IntToStr(FManifest.Count + 1) + '_' + SafeFileName(ExtractFileName(P), 80);
  // cùng ổ đĩa: đổi tên tức thì (không cần chỗ trống); khác ổ: chép rồi xoá
  if SysUtils.RenameFile(P, dst) then
    Result := True
  else if (vs = '') and (Sz > 0) and (DiskFreeOf(FQDir, tot) >= 0) and (DiskFreeOf(FQDir, tot) < Sz + Int64(512) * 1024 * 1024) then
  begin
    // phải chép sang kho chung mà ổ đó không đủ chỗ → để nguyên tệp (không làm đầy ổ hệ thống), nhật ký no-space
    FNoSpace := True;
    Exit;
  end
  else
  begin
    try
      fs := TFileStream.Create(P, fmOpenRead or fmShareDenyWrite);
      try
        fd := TFileStream.Create(dst, fmCreate);
        try
          fd.CopyFrom(fs, 0);
        finally
          fd.Free;
        end;
      finally
        fs.Free;
      end;
      if SysUtils.DeleteFile(P) then
        Result := True
      else
        SysUtils.DeleteFile(dst);
    except
      SysUtils.DeleteFile(dst);
    end;
  end;
  if Result then
  begin
    ln := ExtractFileName(dst) + #9 + P + #9 + IntToStr(Sz) + #9 + RuleId;
    if Safe or (vs <> '') then
      ln := ln + #9 + IfThen(Safe, 'safe', '');   // mục An toàn giữ 1 ngày – PurgeExpired xả sau 1 ngày {noi18n}
    if vs <> '' then
      ln := ln + #9 + ExcludeTrailingPathDelimiter(vs);   // cột 6: kho trên ổ chứa tệp
    FManifest.Add(ln);
    try
      if FManFs = nil then
        FManFs := TFileStream.Create(FQDir + 'manifest.tsv', fmCreate or fmShareDenyWrite);
      ln := ln + LineEnding;
      FManFs.WriteBuffer(ln[1], Length(ln));
    except
      // ghi dần lỗi → vẫn còn bản ghi đầy đủ lúc kết thúc
    end;
  end;
end;

{ Windows: ổ rời / ổ mạng / CD / RAM disk không có Thùng rác – FOF_ALLOWUNDO ở đó là xoá hẳn }
function NoRecycleBin(const P: string): Boolean;
{$IFDEF WINDOWS}
var
  t: UINT;
begin
  if Copy(P, 1, 2) = '\\' then
    Exit(True);   // UNC
  t := GetDriveTypeW(PWideChar(UnicodeString(UTF8Decode(ExtractFileDrive(P) + '\'))));
  Result := t in [DRIVE_REMOVABLE, DRIVE_REMOTE, DRIVE_CDROM, DRIVE_RAMDISK];
end;
{$ELSE}
begin
  Result := False;
end;
{$ENDIF}

{$IFNDEF WINDOWS}{$IFNDEF DARWIN}
{ freedesktop.org Trash: Path= trong .trashinfo phải mã hoá kiểu URL (%XX theo byte UTF-8) – tên có "%", xuống dòng, dấu
  cách… để nguyên thì trình quản lý tệp khôi phục sai chỗ / không đọc được mục }
function TrashEscape(const P: string): string;
const
  HEX: array[0..15] of Char = '0123456789ABCDEF';
var
  c: Char;
begin
  Result := '';
  for c in P do
    if c in ['A'..'Z', 'a'..'z', '0'..'9', '-', '_', '.', '~', '/'] then
      Result := Result + c
    else
      Result := Result + '%' + HEX[Ord(c) shr 4] + HEX[Ord(c) and 15];
end;
{$ENDIF}{$ENDIF}

function TCleanJob.Recycle(const P: string): Boolean;
{$IFDEF WINDOWS}
var
  op: TSHFileOpStructW;
  w: UnicodeString;
begin
  w := UnicodeString(P) + #0#0;
  FillChar(op, SizeOf(op), 0);
  op.wFunc := FO_DELETE;
  op.pFrom := PWideChar(w);
  op.fFlags := FOF_ALLOWUNDO or FOF_NOCONFIRMATION or FOF_SILENT or FOF_NOERRORUI;
  Result := (SHFileOperationW(@op) = 0) and not op.fAnyOperationsAborted and not FileExists(P);
end;
{$ELSE}
var
  trash, base, name, info: string;
  n: Integer;
  sl: TStringList;
begin
  {$IFDEF DARWIN}
  trash := HomeDir + '/.Trash/';
  base := ExtractFileName(P);
  name := base;
  n := 1;
  while FileExists(trash + name) do
  begin
    Inc(n);
    name := ChangeFileExt(base, '') + ' ' + IntToStr(n) + ExtractFileExt(base);
  end;
  Result := SysUtils.RenameFile(P, trash + name);
  {$ELSE}
  // chuẩn freedesktop.org Trash: files/ + info/<tên>.trashinfo
  trash := EnvUtf8('XDG_DATA_HOME');
  if trash = '' then
    trash := HomeDir + '/.local/share';
  trash := trash + '/Trash/';
  ForceDirectories(trash + 'files');
  ForceDirectories(trash + 'info');
  base := ExtractFileName(P);
  name := base;
  n := 1;
  while FileExists(trash + 'files/' + name) or FileExists(trash + 'info/' + name + '.trashinfo') do
  begin
    Inc(n);
    name := ChangeFileExt(base, '') + '.' + IntToStr(n) + ExtractFileExt(base);
  end;
  info := '[Trash Info]' + LineEnding + 'Path=' + TrashEscape(P) + LineEnding + 'DeletionDate=' +
    FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', Now) + LineEnding;
  sl := TStringList.Create;
  try
    sl.Text := info;
    try
      sl.SaveToFile(trash + 'info/' + name + '.trashinfo');
    except
      Exit(False);
    end;
  finally
    sl.Free;
  end;
  Result := SysUtils.RenameFile(P, trash + 'files/' + name);
  if not Result then
    SysUtils.DeleteFile(trash + 'info/' + name + '.trashinfo');
  {$ENDIF}
end;
{$ENDIF}

procedure TCleanJob.RemoveEmptyDirs(const Dir: string; IsBase: Boolean);
var
  sr: TSearchRec;
  d: string;
begin
  d := IncludeTrailingPathDelimiter(Dir);
  if FindFirst(d + '*', faAnyFile or faSymLink{%H-}, sr) = 0 then
  begin
    repeat
      if (sr.Name = '.') or (sr.Name = '..') then
        Continue;
      if ((sr.Attr and faDirectory) <> 0) and ((sr.Attr and faSymLink) = 0) then
        RemoveEmptyDirs(d + sr.Name, False);
    until FindNext(sr) <> 0;
    SysUtils.FindClose(sr);
  end;
  if not IsBase then
    SysUtils.RemoveDir(Dir);   // chỉ thành công khi thư mục rỗng
end;

{ đường dẫn là liên kết (symlink / junction), không theo liên kết }
function IsLinkPath(const P: string): Boolean;
{$IFDEF UNIX}
var
  st: BaseUnix.Stat;
begin
  Result := (fpLStat(P, st) = 0) and fpS_ISLNK(st.st_mode);
end;
{$ELSE}
var
  a: LongInt;
begin
  a := FileGetAttr(P);
  Result := (a <> -1) and ((a and faSymLink{%H-}) <> 0);   // FILE_ATTRIBUTE_REPARSE_POINT
end;
{$ENDIF}

{ tệp hoặc một thư mục giữa tệp và gốc quy tắc là liên kết → dọn sẽ ra ngoài thư mục của quy tắc: từ chối.
  Windows: tệp reparse (nén WOF, OneDrive) là tệp thường – chỉ xét thư mục (như IsLinkEntry của tck_relocate) }
function ViaLink(const P: string; const Bases: TStringArray): Boolean;
var
  d, b, top: string;
begin
  {$IFDEF UNIX}
  if IsLinkPath(P) then
    Exit(True);
  {$ENDIF}
  top := '';
  for b in Bases do
    if (Length(P) > Length(IncludeTrailingPathDelimiter(b))) and
      SameText(Copy(P, 1, Length(IncludeTrailingPathDelimiter(b))), IncludeTrailingPathDelimiter(b)) then
      top := ExcludeTrailingPathDelimiter(b);
  if top = '' then
    Exit(False);   // tệp lẻ / gốc không rõ – đã kiểm lúc quét
  d := ExcludeTrailingPathDelimiter(ExtractFilePath(P));
  while (Length(d) > Length(top)) do
  begin
    if IsLinkPath(d) then
      Exit(True);
    d := ExcludeTrailingPathDelimiter(ExtractFilePath(d));
  end;
  Result := False;
end;

procedure TCleanJob.CleanFiles(R: TRuleResult; Mode: Integer);
var
  safeKeep: Boolean;
  i: Integer;
  act, a, p, rid: string;
  ok: Boolean;
  sz: Int64;
  b, d, nb: string;
  dirs: TStringList;
  k: Integer;
  {$IFDEF WINDOWS}
  batchAt: TDateTime;
  batch: TStringList;   // Thùng rác theo lô (Windows): một lần SHFileOperation cho nhiều tệp – 100 000 tệp không mất hàng chục phút
  batchSz: array of Int64;
  {$ENDIF}

  // DoneAct: việc đã làm được (có thể khác act – VD Thùng rác lỗi → cách ly); lỗi thì ghi theo việc định làm (act)
  procedure Finish(const Path: string; Size: Int64; const DoneAct: string; Ok: Boolean);
  begin
    if Ok then
    begin
      Inc(Run.Files);
      Inc(Run.Bytes, Size);
      if DoneAct = 'quarantine' then
        Inc(Run.Quarantined, Size)
      else
        Inc(Run.Freed, Size);
      Log(DoneAct, rid, Path, Size, 'ok');
      dirs.Add(ExcludeTrailingPathDelimiter(ExtractFilePath(Path)));
    end
    else
    begin
      Inc(Run.Failed);
      // không đủ chỗ cho kho cách ly chung (tệp ở ổ không tạo được kho riêng) → ghi rõ, tệp để nguyên
      Log(act, rid, Path, Size, IfThen(FNoSpace, 'no-space', 'locked'));
      if Errors.Count < 500 then
        Errors.Add(Path);
    end;
    FCs.Enter;
    Inc(FDoneBytes, Size);
    Inc(FDoneFiles);
    FCs.Leave;
  end;

  {$IFDEF WINDOWS}
  procedure FlushBatch;
  var
    w: UnicodeString;
    op: TSHFileOpStructW;
    q: Integer;
    okq: Boolean;
  begin
    if batch.Count = 0 then
      Exit;
    w := '';
    for q := 0 to batch.Count - 1 do
      w := w + UnicodeString(batch[q]) + #0;
    w := w + #0;
    FillChar(op, SizeOf(op), 0);
    op.wFunc := FO_DELETE;
    op.pFrom := PWideChar(w);
    op.fFlags := FOF_ALLOWUNDO or FOF_NOCONFIRMATION or FOF_SILENT or FOF_NOERRORUI;
    batchAt := Now;
    SHFileOperationW(@op);
    // kết quả từng tệp: không còn = đã vào Thùng rác; còn (lô dừng giữa chừng, tệp bị khoá) → thử riêng rồi cách ly như trước
    for q := 0 to batch.Count - 1 do
    begin
      FNoSpace := False;
      if not FileExists(batch[q]) then
        Finish(batch[q], batchSz[q], 'recycle', True)
      else if (FileAge(batch[q]) <> -1) and (FileDateToDateTime(FileAge(batch[q])) > batchAt) then
      begin
        // ứng dụng vừa tạo lại tệp cùng tên sau khi lô chạy – tệp mới, không dọn
        Log(act, rid, batch[q], batchSz[q], 'skip');
        FCs.Enter;
        Inc(FDoneFiles);
        FCs.Leave;
      end
      else if Recycle(batch[q]) then
        Finish(batch[q], batchSz[q], 'recycle', True)
      else
      begin
        okq := Quarantine(batch[q], batchSz[q], rid, False);
        Finish(batch[q], batchSz[q], 'quarantine', okq);
      end;
    end;
    batch.Clear;
  end;
  {$ENDIF}

begin
  rid := R.Rule.Id;
  {$IFDEF WINDOWS}
  batch := TStringList.Create;
  batchSz := nil;
  {$ENDIF}
  act := ActionFor(R.Rule, Mode);
  // 'safe' (xả sau 1 ngày) CHỈ khi cách ly vì "Giữ cả mục An toàn 1 ngày" – chọn Luôn cách ly thì giữ đủ số ngày như mục khác
  safeKeep := (R.Rule.Risk = 0) and (Mode = CM_BY_RISK) and Store.Settings.SafeKeepDay;
  dirs := TStringList.Create;   // thư mục cha của tệp đã dọn – chỉ những thư mục này mới được thử gỡ khi rỗng
  dirs.Sorted := True;
  dirs.Duplicates := dupIgnore;
  try
  for i := 0 to R.Files.Count - 1 do
  begin
    if FCancel then
    begin
      {$IFDEF WINDOWS}
      FlushBatch;   // lô đang chờ: làm nốt cho nhật ký / tiến độ khớp (tối đa 199 tệp đã chọn)
      {$ENDIF}
      Exit;
    end;
    p := R.Files[i];
    sz := R.Sizes[i];
    FCs.Enter;
    FCur := p;
    FCs.Leave;
    if not FileExists(p) then
    begin
      Log(act, rid, p, sz, 'gone');
      Continue;
    end;
    // tên có tab / xuống dòng làm lệch cột manifest.tsv / nhật ký → hoàn tác sai chỗ: bỏ qua
    if (Pos(#9, p) > 0) or (Pos(#10, p) > 0) or (Pos(#13, p) > 0) then
    begin
      Log(act, rid, StringReplace(StringReplace(p, #9, ' ', [rfReplaceAll]), #10, ' ', [rfReplaceAll]), sz, 'skip');
      Continue;
    end;
    // kiểm tra lại lúc dọn: tệp vừa được ghi sau khi quét (trẻ hơn MinAge) hoặc đã thành liên kết → bỏ qua
    if ((R.Rule.MinAge > 0) and (FileAge(p) <> -1) and (FileDateToDateTime(FileAge(p)) > Now - R.Rule.MinAge)) or
      ViaLink(p, R.Bases) then
    begin
      Log(act, rid, p, sz, 'skip');
      Continue;
    end;
    a := act;
    FNoSpace := False;
    {$IFDEF WINDOWS}
    if (a = 'recycle') and not NoRecycleBin(p) then
    begin
      batch.Add(p);
      if Length(batchSz) < batch.Count then
        SetLength(batchSz, batch.Count + 256);
      batchSz[batch.Count - 1] := sz;
      if batch.Count >= 200 then
        FlushBatch;
      Continue;
    end;
    {$ENDIF}
    if a = 'quarantine' then
      ok := Quarantine(p, sz, rid, safeKeep)
    else if a = 'recycle' then
    begin
      // ổ không có Thùng rác (USB, ổ mạng – SHFileOperation sẽ xoá hẳn mà vẫn báo thành công) hoặc Thùng rác khác hệ tệp
      // (Linux / macOS: đổi tên sang ~/.local/share/Trash báo lỗi) → cách ly thay vì xoá hẳn / bỏ qua: vẫn hoàn tác được
      if NoRecycleBin(p) then
        ok := False
      else
        ok := Recycle(p);
      if not ok and FileExists(p) then
      begin
        a := 'quarantine';
        ok := Quarantine(p, sz, rid, False);
      end;
    end
    else
      ok := SysUtils.DeleteFile(p);
    Finish(p, sz, a, ok);
  end;
  {$IFDEF WINDOWS}
  FlushBatch;
  {$ENDIF}
  // thư mục rỗng còn lại: chỉ thư mục vừa có tệp được dọn, đi ngược lên tới (không gồm) thư mục gốc của quy tắc – không đụng
  // thư mục rỗng sẵn có của người dùng (VD thư mục tự tạo trong Tải về, /var/log/<dịch vụ>); thư mục rác chọn nguyên khối
  // (KillBase – dự án ít dùng, tệp còn sót) thì gỡ cả cây rỗng
  if (R.Rule.Kind = rkFiles) and R.Rule.Recurse then
  begin
    if R.Rule.KillBase then
      for b in R.Bases do
        RemoveEmptyDirs(b, False)
    else
      for k := dirs.Count - 1 downto 0 do
      begin
        d := dirs[k];
        repeat
          nb := '';
          for b in R.Bases do
            if (Length(d) > Length(ExcludeTrailingPathDelimiter(b))) and
              SameText(Copy(d, 1, Length(IncludeTrailingPathDelimiter(b))), IncludeTrailingPathDelimiter(b)) then
              nb := b;
          if nb = '' then
            Break;   // tới thư mục gốc (hoặc ngoài) – dừng
          if not SysUtils.RemoveDir(d) then
            Break;   // còn tệp / thư mục khác – dừng
          d := ExcludeTrailingPathDelimiter(ExtractFilePath(d));
        until False;
      end;
  end;
  finally
    dirs.Free;
    {$IFDEF WINDOWS}
    batch.Free;
    {$ENDIF}
  end;
end;

procedure TCleanJob.CleanCommand(R: TRuleResult);
var
  exe, outp: string;
  rc: Integer;
begin
  exe := RuleCmdExe(R.Rule);
  if exe = '' then
    Exit;
  FCs.Enter;
  FCur := R.Rule.Cmd.Replace('|', ' ');
  FCs.Leave;
  rc := RunCapture(exe, RuleCmdArgs(R.Rule), outp, 30 * 60000);
  if rc = 0 then
    Log('command', R.Rule.Id, FCur, 0, 'ok')
  else
  begin
    Inc(Run.Failed);
    Log('command', R.Rule.Id, FCur, 0, 'exit ' + IntToStr(rc) + ': ' + Copy(Trim(outp), 1, 200));
    Errors.Add(FCur + ' → ' + IntToStr(rc));
  end;
end;

procedure TCleanJob.CleanDocker(R: TRuleResult);
var
  exe, outp: string;
  rc: Integer;
  b0: Int64;
begin
  exe := FindTool('docker');
  if exe = '' then
    Exit;
  b0 := Max(R.Bytes, 0);
  FCs.Enter;
  FCur := 'docker builder prune -f · docker image prune -f';
  FCs.Leave;
  // chỉ bộ đệm build và image lơ lửng (<none>) – không đụng container, volume, image đang dùng
  rc := RunCapture(exe, ['builder', 'prune', '-f'], outp, 20 * 60000);
  if rc = 0 then
    rc := RunCapture(exe, ['image', 'prune', '-f'], outp, 20 * 60000);
  if rc = 0 then
  begin
    Inc(Run.Bytes, b0);
    Inc(Run.Freed, b0);
    Log('command', R.Rule.Id, FCur, b0, 'ok');
  end
  else
  begin
    Inc(Run.Failed);
    Log('command', R.Rule.Id, FCur, 0, 'exit ' + IntToStr(rc));
    Errors.Add('docker → ' + IntToStr(rc));
  end;
end;

procedure TCleanJob.CleanRecycleBin(R: TRuleResult);
{$IFDEF WINDOWS}
const
  SHERB_NOCONFIRMATION = 1;
  SHERB_NOPROGRESSUI = 2;
  SHERB_NOSOUND = 4;
var
  hr: HRESULT;
begin
  hr := SHEmptyRecycleBinW(0, nil, SHERB_NOCONFIRMATION or SHERB_NOPROGRESSUI or SHERB_NOSOUND);
  if Succeeded(hr) or (hr = HRESULT($8000FFFF)) then   // E_UNEXPECTED = thùng rác đã rỗng
  begin
    Inc(Run.Bytes, Max(R.Bytes, 0));
    Inc(Run.Freed, Max(R.Bytes, 0));
    Inc(Run.Files, R.Count);
    Log('command', R.Rule.Id, 'SHEmptyRecycleBin', R.Bytes, 'ok');
  end
  else
  begin
    Inc(Run.Failed);
    Log('command', R.Rule.Id, 'SHEmptyRecycleBin', 0, 'hr ' + IntToHex(hr, 8));
  end;
end;
{$ELSE}
  // Linux / macOS: kết quả quét đã liệt kê từng tệp trong Thùng rác → xoá hẳn (không đưa Thùng rác vào Thùng rác)
var
  b: string;
begin
  CleanFiles(R, CM_DELETE);
  // thư mục đã bỏ vào Thùng rác còn lại rỗng
  for b in R.Bases do
    RemoveEmptyDirs(b, True);
end;
{$ENDIF}

procedure TCleanJob.Execute(const Results: TRuleResults; Mode: Integer);
var
  r: TRuleResult;
  ids, runApp: string;
begin
  if Mode < 0 then
    Mode := Store.Settings.CleanMode;
  FTotalBytes := 0;
  for r in Results do
    if r.Selected and r.Available and not r.NeedAdmin and (r.Rule.Kind <> rkReport) and (r.Bytes > 0) then
      Inc(FTotalBytes, r.Bytes);
  ids := '';
  for r in Results do
  begin
    if FCancel then
      Break;
    if not (r.Selected and r.Available) or r.NeedAdmin or (r.Rule.Kind = rkReport) then
      Continue;
    // trạng thái lúc quét có thể đã cũ (quét xong vài phút / vài giờ mới bấm dọn): hỏi lại ứng dụng đang mở
    // (biến cục bộ – không ghi vào kết quả quét mà giao diện đang đọc)
    runApp := r.Running;
    if Length(r.Rule.Close) > 0 then
      runApp := RunningOf(r.Rule.Close);
    if runApp <> '' then
    begin
      Log('skip', r.Rule.Id, '', 0, 'running: ' + runApp);
      Errors.Add(Format(_('%s: bỏ qua vì %s đang chạy'), [RuleName(r.Rule), runApp]));
      Continue;
    end;
    if ids <> '' then
      ids := ids + ',';
    ids := ids + r.Rule.Id;
    case r.Rule.Kind of
      rkCommand:
        begin
          Inc(FCmds);
          CleanCommand(r);
        end;
      rkDocker:
        begin
          Inc(FCmds);
          CleanDocker(r);
        end;
      rkRecycleBin:
        begin
          Inc(FCmds);
          CleanRecycleBin(r);
        end;
    else
      CleanFiles(r, Mode);
    end;
  end;
  Run.Rules := ids;
  Run.Log := LogDir + Run.Id + '.csv';
  try
    FLog.SaveToFile(Run.Log);
  except
    Run.Log := '';
  end;
  FreeAndNil(FManFs);
  GQBytes := -1;
  if FManifest.Count > 0 then
    try
      FManifest.SaveToFile(FQDir + 'manifest.tsv');
    except
    end;
  if (ids <> '') and ((Run.Files > 0) or (Run.Failed > 0) or (FCmds > 0)) then
    DropEmptyStores;
    Store.AddRun(Run);
    if Policy.ReportDir <> '' then
      PolicyReportRun(Run);   // báo cáo tập trung của tổ chức – lỗi mạng không làm hỏng lần dọn
end;

{ ---------- TCleanThread ---------- }

constructor TCleanThread.Create(const Results: TRuleResults; const Source: string; Mode: Integer);
begin
  FResults := Results;
  FMode := Mode;
  Job := TCleanJob.Create(Source);
  FreeOnTerminate := False;
  inherited Create(False);
end;

destructor TCleanThread.Destroy;
begin
  Job.Free;
  inherited Destroy;
end;

procedure TCleanThread.Execute;
begin
  try
    Job.Execute(FResults, FMode);
  except
    on E: Exception do
      Job.Errors.Add(E.Message);
  end;
  Done := True;
end;

{ ---------- hoàn tác / xả cách ly ---------- }

function DirBytes(const Dir: string): Int64;
var
  sr: TSearchRec;
  d: string;
begin
  Result := 0;
  d := IncludeTrailingPathDelimiter(Dir);
  if FindFirst(d + '*', faAnyFile or faSymLink{%H-}, sr) = 0 then
  begin
    repeat
      if (sr.Name = '.') or (sr.Name = '..') then
        Continue;
      if (sr.Attr and faSymLink{%H-}) <> 0 then
        Continue
      else if (sr.Attr and faDirectory) <> 0 then
        Inc(Result, DirBytes(d + sr.Name))
      else
        Inc(Result, sr.Size);
    until FindNext(sr) <> 0;
    SysUtils.FindClose(sr);
  end;
end;

function KillDir(const Dir: string): Boolean;
var
  sr: TSearchRec;
  d: string;
begin
  d := IncludeTrailingPathDelimiter(Dir);
  if FindFirst(d + '*', faAnyFile or faSymLink{%H-}, sr) = 0 then
  begin
    repeat
      if (sr.Name = '.') or (sr.Name = '..') then
        Continue;
      if ((sr.Attr and faDirectory) <> 0) and ((sr.Attr and faSymLink) = 0) then
        KillDir(d + sr.Name)
      else
        SysUtils.DeleteFile(d + sr.Name);
    until FindNext(sr) <> 0;
    SysUtils.FindClose(sr);
  end;
  Result := SysUtils.RemoveDir(Dir);
end;

{ chuyển tệp khác ổ / khác hệ tệp (rename báo EXDEV): chép giữ ngày sửa rồi xoá bản cũ }
function MoveByCopy(const Src, Dst: string): Boolean;
var
  fs, fd: TFileStream;
begin
  Result := False;
  try
    fs := TFileStream.Create(Src, fmOpenRead or fmShareDenyWrite);
    try
      fd := TFileStream.Create(Dst, fmCreate);
      try
        fd.CopyFrom(fs, 0);
      finally
        fd.Free;
      end;
    finally
      fs.Free;
    end;
    FileSetDate(Dst, FileAge(Src));
    Result := SysUtils.DeleteFile(Src);
    if not Result then
      SysUtils.DeleteFile(Dst);
  except
    SysUtils.DeleteFile(Dst);
  end;
end;

function UndoRunUnlocked(const RunId: string; out Restored, Failed: Integer): Boolean;
var
  qd, ln, dst, src: string;
  vols: TStringArray;
  sl, left: TStringList;
  parts: TStringArray;
begin
  GQBytes := -1;
  Restored := 0;
  Failed := 0;
  Result := False;
  if (RunId = '') or (Pos('..', RunId) > 0) or (Pos(PathDelim, RunId) > 0) then
    Exit;
  qd := QuarantineRoot + RunId + PathDelim;
  if not FileExists(qd + 'manifest.tsv') then
    Exit;
  vols := VolStoresOf(RunId);
  sl := TStringList.Create;
  left := TStringList.Create;
  try
    sl.LoadFromFile(qd + 'manifest.tsv');
    for ln in sl do
    begin
      parts := ln.Split([#9]);
      if Length(parts) < 2 then
        Continue;
      dst := parts[1];
      src := QFileOf(RunId, parts);   // kho chung hoặc kho trên ổ chứa tệp (cột 6)
      if src = '' then
      begin
        Inc(Failed);   // bảng kê bị sửa: tên ngoài kho cách ly – không chuyển
        left.Add(ln);
        Continue;
      end;
      if FileExists(dst) then
      begin
        Inc(Failed);   // đã có tệp mới cùng tên – giữ nguyên tệp mới, tệp cũ vẫn trong cách ly
        left.Add(ln);
        Continue;
      end;
      ForceDirectories(ExtractFileDir(dst));
      if SysUtils.RenameFile(src, dst) or MoveByCopy(src, dst) then
        Inc(Restored)
      else
      begin
        Inc(Failed);
        left.Add(ln);
      end;
    end;
    // còn tệp chưa trả được: bảng kê chỉ giữ các dòng đó để lần sau thử lại
    if Failed > 0 then
      try
        left.SaveToFile(qd + 'manifest.tsv');
      except
      end;
  finally
    sl.Free;
    left.Free;
  end;
  Result := Restored > 0;
  if Failed = 0 then
  begin
    KillDir(qd);
    for src in vols do
      KillVolStore(src);
  end;
  if Failed = 0 then   // còn tệp chưa trả được → vẫn cho bấm Hoàn tác lần nữa
    Store.PatchRun(RunId, 0, 0, True, False);
end;

function PurgeRunUnlocked(const RunId: string): Int64;
var
  qd, v: string;
begin
  GQBytes := -1;
  Result := 0;
  if (RunId = '') or (Pos('..', RunId) > 0) or (Pos(PathDelim, RunId) > 0) then
    Exit;
  qd := QuarantineRoot + RunId;
  // ổ chứa kho đang không truy cập được (USB rút ra, ổ mạng mất kết nối, BitLocker chưa mở) → giữ nguyên cả lần dọn,
  // lần xả sau làm tiếp – không xoá bảng kê rồi bỏ sót thư mục ẩn trên ổ đó
  for v in VolStoresOf(RunId) do
    if not DirectoryExists(ExtractFileDir(ExtractFileDir(v))) then
    begin
      Inc(QuarOffline);
      Exit;
    end;
  // kho trên các ổ khác (đọc trước khi gỡ manifest ở kho chung)
  for v in VolStoresOf(RunId) do
    if DirectoryExists(v) then
    begin
      Inc(Result, DirBytes(v));
      KillVolStore(v);
    end;
  if DirectoryExists(qd) then
  begin
    Inc(Result, DirBytes(qd));
    KillDir(qd);
  end;
  Store.PatchRun(RunId, 0, 0, False, True);
end;

function RunIdDate(const Id: string; out D: TDateTime): Boolean;
var
  y, m, dd, h, n, s: Integer;
begin
  Result := (Length(Id) >= 15) and TryStrToInt(Copy(Id, 1, 4), y) and TryStrToInt(Copy(Id, 5, 2), m) and
    TryStrToInt(Copy(Id, 7, 2), dd) and TryStrToInt(Copy(Id, 10, 2), h) and TryStrToInt(Copy(Id, 12, 2), n) and
    TryStrToInt(Copy(Id, 14, 2), s) and TryEncodeDateTime(y, m, dd, h, n, s, 0, D);
end;

{ lần dọn bị ngắt (app tắt / mất điện giữa chừng): kho cách ly có manifest.tsv nhưng chưa có bản ghi lịch sử → thêm bản ghi
  "bị ngắt giữa chừng" để Lịch sử & cách ly hoàn tác được (bỏ qua thư mục vừa ghi trong 10 phút – có thể đang dọn ở phiên khác) }
procedure RecoverInterruptedRuns;
var
  sr: TSearchRec;
  mf, ln: string;
  sl, ids: TStringList;
  parts: TStringArray;
  ri: TRunInfo;
begin
  if FindFirst(QuarantineRoot + '*', faDirectory, sr) <> 0 then
    Exit;
  repeat
    if (sr.Name = '.') or (sr.Name = '..') or ((sr.Attr and faDirectory) = 0) then
      Continue;
    mf := QuarantineRoot + sr.Name + PathDelim + 'manifest.tsv';
    if not FileExists(mf) or Store.HasRunInFile(sr.Name) or
      (FileDateToDateTime(FileAge(mf)) > Now - 10 / 1440) then
      Continue;
    ri := Default(TRunInfo);
    ri.Id := sr.Name;
    if not RunIdDate(sr.Name, ri.At) then
      ri.At := FileDateToDateTime(FileAge(mf));
    ri.Source := 'interrupted';   {noi18n}
    sl := TStringList.Create;
    ids := TStringList.Create;
    try
      ids.Sorted := True;
      ids.Duplicates := dupIgnore;
      try
        sl.LoadFromFile(mf);
      except
        sl.Clear;
      end;
      for ln in sl do
      begin
        parts := ln.Split([#9]);
        if Length(parts) < 3 then
          Continue;
        Inc(ri.Files);
        Inc(ri.Bytes, StrToInt64Def(parts[2], 0));
        Inc(ri.Quarantined, StrToInt64Def(parts[2], 0));
        if Length(parts) >= 4 then
          ids.Add(parts[3]);
      end;
      ids.Delimiter := ',';
      ids.StrictDelimiter := True;
      ri.Rules := ids.DelimitedText;
    finally
      sl.Free;
      ids.Free;
    end;
    if ri.Files > 0 then
      Store.AddRun(ri);
  until FindNext(sr) <> 0;
  SysUtils.FindClose(sr);
end;

{ mục An toàn giữ 1 ngày (Settings.SafeKeepDay – cột 5 'safe' trong manifest.tsv): quá 1 ngày thì xoá hẳn riêng các tệp đó }
function PurgeSafeLines(const RunId: string): Int64;
var
  qd: string;
  sl, left: TStringList;
  ln: string;
  parts: TStringArray;
  nLeft: Integer;
  v: string;
  sz: Int64;
begin
  Result := 0;
  nLeft := -1;
  qd := QuarantineRoot + RunId + PathDelim;
  if not FileExists(qd + 'manifest.tsv') then
    Exit;
  sl := TStringList.Create;
  left := TStringList.Create;
  try
    try
      sl.LoadFromFile(qd + 'manifest.tsv');
    except
      Exit;
    end;
    for ln in sl do
    begin
      parts := ln.Split([#9]);
      // tệp ở ổ đang không truy cập được: giữ dòng (không tính là đã xả)
      if (Length(parts) >= 6) and (parts[5] <> '') and not DirectoryExists(ExtractFileDir(ExtractFileDir(parts[5]))) then
      begin
        left.Add(ln);
        Continue;
      end;
      if (Length(parts) >= 5) and (parts[4] = 'safe') and (QFileOf(RunId, parts) <> '') then   {noi18n}
      begin
        sz := FileSizeOf(QFileOf(RunId, parts));
        if (not FileExists(QFileOf(RunId, parts))) or SysUtils.DeleteFile(QFileOf(RunId, parts)) then
        begin
          if sz > 0 then
            Inc(Result, sz);
          Continue;
        end;
      end;
      left.Add(ln);
    end;
    if left.Count = sl.Count then
      Exit;
    nLeft := left.Count;
    if nLeft = 0 then
    begin
      for v in VolStoresOf(RunId) do
        KillVolStore(v);
      KillDir(qd);
    end
    else
      left.SaveToFile(qd + 'manifest.tsv');
  finally
    sl.Free;
    left.Free;
  end;
  GQBytes := -1;
  Store.PatchRun(RunId, -Result, Result, False, nLeft = 0);
end;

function PurgeExpiredUnlocked: Int64;
var
  sr: TSearchRec;
  d: TDateTime;
  days: Integer;
begin
  GQBytes := -1;
  Result := 0;
  try
    RecoverInterruptedRuns;
  except
  end;
  days := Store.Settings.QuarantineDays;
  if FindFirst(QuarantineRoot + '*', faDirectory, sr) = 0 then
  begin
    repeat
      if (sr.Name = '.') or (sr.Name = '..') or ((sr.Attr and faDirectory) = 0) then
        Continue;
      if RunIdDate(sr.Name, d) and (DaysBetween(Now, d) >= days) then
        Inc(Result, PurgeRunUnlocked(sr.Name))
      else if RunIdDate(sr.Name, d) and (Now - d >= 1) then
        Inc(Result, PurgeSafeLines(sr.Name));
    until FindNext(sr) <> 0;
    SysUtils.FindClose(sr);
  end;
end;

{ dung lượng đang cách ly – nhớ kết quả (đi hết kho cách ly rất chậm khi có node_modules); dọn / hoàn tác / xả thì tính lại }
function QuarantineBytes: Int64;
var
  i: Integer;
  runs: TRunArray;
begin
  // cộng từ lịch sử (đã cập nhật khi dọn / trả / xả) – không duyệt cả kho cách ly trên luồng giao diện
  // (node_modules đã cách ly có thể hàng trăm nghìn tệp → treo cửa sổ mỗi lần làm mới Lịch sử)
  if (GQBytes < 0) or (SecondsBetween(Now, GQAt) > 120) then
  begin
    GQBytes := 0;
    runs := Store.ReadRunsFile;   // bản riêng – tiến trình khác (dọn tự động, dòng lệnh) có thể vừa thêm lần dọn
    for i := 0 to High(runs) do
      if not runs[i].Undone and not runs[i].Purged and (runs[i].Quarantined > 0) and
        DirectoryExists(QuarantineRoot + runs[i].Id) then
        Inc(GQBytes, runs[i].Quarantined);
    GQAt := Now;
  end;
  Result := GQBytes;
end;


{ ---------- khoá kho cách ly quanh các thao tác đọc-sửa-ghi manifest.tsv ---------- }

function UndoRun(const RunId: string; out Restored, Failed: Integer): Boolean;
var
  h: PtrInt;
begin
  Restored := 0;
  Failed := 0;
  Result := False;
  h := QuarLock;
  QuarBusy := h < 0;
  if QuarBusy then
    Exit;   // tiến trình khác (dọn tự động, dòng lệnh) đang sửa kho cách ly – không làm khi chưa có khoá
  try
    Result := UndoRunUnlocked(RunId, Restored, Failed);
  finally
    QuarUnlock(h);
  end;
end;

function PurgeRun(const RunId: string): Int64;
var
  h: PtrInt;
begin
  Result := 0;
  QuarOffline := 0;
  h := QuarLock;
  QuarBusy := h < 0;
  if QuarBusy then
    Exit;
  try
    Result := PurgeRunUnlocked(RunId);
  finally
    QuarUnlock(h);
  end;
end;

function PurgeExpired: Int64;
var
  h: PtrInt;
begin
  Result := 0;
  QuarOffline := 0;
  h := QuarLock;
  QuarBusy := h < 0;
  if QuarBusy then
    Exit;   // lần sau xả tiếp
  try
    Result := PurgeExpiredUnlocked;
  finally
    QuarUnlock(h);
  end;
end;

end.
