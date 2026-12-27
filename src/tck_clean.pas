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
    FCmds: Integer;
    procedure Log(const Action, RuleId, Path: string; Size: Int64; const Res: string);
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

implementation

uses
  {$IFDEF WINDOWS}Windows, ShellApi,{$ENDIF}
  {$IFDEF UNIX}BaseUnix,{$ENDIF}
  StrUtils, Math, DateUtils, tck_sys, tck_i18n;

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
function TCleanJob.Quarantine(const P: string; Sz: Int64; const RuleId: string; Safe: Boolean): Boolean;
var
  dst, ln: string;
  fs, fd: TFileStream;
begin
  Result := False;
  if FQDir = '' then
  begin
    FQDir := QuarantineRoot + Run.Id + PathDelim;
    ForceDirectories(FQDir);
  end;
  dst := FQDir + IntToStr(FManifest.Count + 1) + '_' + SafeFileName(ExtractFileName(P), 80);
  // cùng ổ đĩa: đổi tên tức thì; khác ổ: chép rồi xoá
  if SysUtils.RenameFile(P, dst) then
    Result := True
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
    if Safe then
      ln := ln + #9 + 'safe';   // mục An toàn giữ 1 ngày – PurgeExpired xả sau 1 ngày {noi18n}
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
begin
  rid := R.Rule.Id;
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
      Exit;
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
    if ok then
    begin
      Inc(Run.Files);
      Inc(Run.Bytes, sz);
      if a = 'quarantine' then
        Inc(Run.Quarantined, sz)
      else
        Inc(Run.Freed, sz);
      Log(a, rid, p, sz, 'ok');
      dirs.Add(ExcludeTrailingPathDelimiter(ExtractFilePath(p)));
    end
    else
    begin
      Inc(Run.Failed);
      Log(act, rid, p, sz, 'locked');
      if Errors.Count < 500 then
        Errors.Add(p);
    end;
    FCs.Enter;
    Inc(FDoneBytes, sz);
    Inc(FDoneFiles);
    FCs.Leave;
  end;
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
    Store.AddRun(Run);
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
  qd, ln, dst: string;
  sl, left: TStringList;
  parts: TStringArray;
  k: Integer;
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
      if not SafeQName(parts[0]) then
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
      if SysUtils.RenameFile(qd + parts[0], dst) or MoveByCopy(qd + parts[0], dst) then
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
    KillDir(qd);
  Store.Lock;
  try
    Store.LoadRuns;
    k := Store.RunIndex(RunId);
    if (k >= 0) and (Failed = 0) then   // còn tệp chưa trả được → vẫn cho bấm Hoàn tác lần nữa
    begin
      Store.Runs[k].Undone := True;
      Store.SaveRuns;
    end;
  finally
    Store.Unlock;
  end;
end;

function PurgeRunUnlocked(const RunId: string): Int64;
var
  qd: string;
  k: Integer;
begin
  GQBytes := -1;
  Result := 0;
  if (RunId = '') or (Pos('..', RunId) > 0) or (Pos(PathDelim, RunId) > 0) then
    Exit;
  qd := QuarantineRoot + RunId;
  if DirectoryExists(qd) then
  begin
    Result := DirBytes(qd);
    KillDir(qd);
  end;
  Store.Lock;
  try
    Store.LoadRuns;
    k := Store.RunIndex(RunId);
    if k >= 0 then
    begin
      Store.Runs[k].Purged := True;
      Store.SaveRuns;
    end;
  finally
    Store.Unlock;
  end;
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
    if not FileExists(mf) or (Store.RunIndex(sr.Name) >= 0) or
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
  k, nLeft: Integer;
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
      if (Length(parts) >= 5) and (parts[4] = 'safe') and SafeQName(parts[0]) then   {noi18n}
      begin
        sz := FileSizeOf(qd + parts[0]);
        if (not FileExists(qd + parts[0])) or SysUtils.DeleteFile(qd + parts[0]) then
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
      KillDir(qd)
    else
      left.SaveToFile(qd + 'manifest.tsv');
  finally
    sl.Free;
    left.Free;
  end;
  GQBytes := -1;
  Store.Lock;
  try
    Store.LoadRuns;
    k := Store.RunIndex(RunId);
    if k >= 0 then
    begin
      Store.Runs[k].Quarantined := Max(0, Store.Runs[k].Quarantined - Result);
      Inc(Store.Runs[k].Freed, Result);
      if nLeft = 0 then
        Store.Runs[k].Purged := True;
      Store.SaveRuns;
    end;
  finally
    Store.Unlock;
  end;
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
begin
  // cộng từ lịch sử (đã cập nhật khi dọn / trả / xả) – không duyệt cả kho cách ly trên luồng giao diện
  // (node_modules đã cách ly có thể hàng trăm nghìn tệp → treo cửa sổ mỗi lần làm mới Lịch sử)
  if (GQBytes < 0) or (SecondsBetween(Now, GQAt) > 120) then
  begin
    GQBytes := 0;
    Store.Lock;
    try
      Store.LoadRuns;   // tiến trình khác (dọn tự động, dòng lệnh) có thể vừa thêm lần dọn
      for i := 0 to High(Store.Runs) do
        if not Store.Runs[i].Undone and not Store.Runs[i].Purged and (Store.Runs[i].Quarantined > 0) and
          DirectoryExists(QuarantineRoot + Store.Runs[i].Id) then
          Inc(GQBytes, Store.Runs[i].Quarantined);
    finally
      Store.Unlock;
    end;
    GQAt := Now;
  end;
  Result := GQBytes;
end;


{ ---------- khoá kho cách ly quanh các thao tác đọc-sửa-ghi manifest.tsv ---------- }

function UndoRun(const RunId: string; out Restored, Failed: Integer): Boolean;
var
  h: PtrInt;
begin
  h := QuarLock;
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
  h := QuarLock;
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
  h := QuarLock;
  try
    Result := PurgeExpiredUnlocked;
  finally
    QuarUnlock(h);
  end;
end;

end.
