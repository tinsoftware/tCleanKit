{ tCleanKit – Zalo PC: tìm thư mục dữ liệu, các tài khoản đã đăng nhập trên máy (thư mục con tên là dãy số), dung lượng
  từng phần (bộ đệm · tệp nhận · dữ liệu tài khoản), chuyển dữ liệu Zalo sang ổ khác bằng junction (mklink /J) có
  kiểm tra và hoàn tác. Nhãn tài khoản do người dùng tự đặt (Store.ZaloNames) – dữ liệu cá nhân, chỉ lưu trên máy.
  Đường dẫn Zalo PC tổng hợp từ tài liệu công khai, chưa kiểm chứng trên mọi phiên bản – xem docs/thuat-ngu.md.
  Không phụ thuộc LCL. Chuyển dữ liệu: chỉ Windows. }
unit tck_zalo;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TZaloAccount = record
    Id: string;          // mã thư mục (dãy số)
    Dir: string;
    Bytes: Int64;
    Files: Integer;
    Changed: TDateTime;  // lần sửa gần nhất của thư mục (≈ lần dùng gần nhất)
  end;
  TZaloAccounts = array of TZaloAccount;

  TZaloPlace = record
    Kind: string;        // 'data' | 'local' | 'received' | 'zalodata'
    Dir: string;
    Bytes: Int64;
    Files: Integer;
    IsJunction: Boolean; // đã chuyển sang ổ khác
    Target: string;      // đích junction (nếu có)
  end;
  TZaloPlaces = array of TZaloPlace;

  TZaloInfo = record
    Installed: Boolean;
    Running: Boolean;
    Places: TZaloPlaces;
    Accounts: TZaloAccounts;
    Total: Int64;
  end;

  TMoveProgress = procedure(const Cur: string; Done, Total: Int64) of object;

{ đọc thông tin Zalo (đo dung lượng – có thể mất vài giây) }
function ZaloScan: TZaloInfo;
function ZaloPlaceName(const Kind: string): string;
{ tên hiển thị tài khoản: nhãn người dùng đặt, hoặc "Tài khoản …1234" }
function ZaloAccountLabel(const Id: string): string;
{ chuyển thư mục Src sang DestRoot\<tên> rồi tạo junction ở chỗ cũ. Zalo phải đóng. Đủ chỗ trống. Kiểm tra số tệp &
  dung lượng trước khi xoá bản cũ. Ghi DataDir/zalo-moves.tsv để hoàn tác. }
function ZaloMove(const Src, DestRoot: string; OnProgress: TMoveProgress; out Err: string): Boolean;
{ đưa dữ liệu về chỗ cũ (bỏ junction) }
function ZaloUnmove(const Src: string; OnProgress: TMoveProgress; out Err: string): Boolean;
{ thư mục là junction / liên kết – trả đích }
function LinkTarget(const Dir: string; out Target: string): Boolean;
{ đo thư mục (không đi theo liên kết) }
procedure DirStats(const Dir: string; out Bytes: Int64; out Files: Integer);

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  StrUtils, Math, tck_sys, tck_i18n, tck_rules, tck_scan, tck_model;

const
  ZALO_EXE = 'Zalo.exe';   {noi18n}

function EnvDir(const V, Sub: string): string;
var
  e: string;
begin
  e := EnvUtf8(V);
  if e = '' then
    Result := ''
  else
    Result := IncludeTrailingPathDelimiter(e) + Sub;
end;

procedure DirStats(const Dir: string; out Bytes: Int64; out Files: Integer);

  procedure Walk(const D: string; Depth: Integer);
  var
    sr: TSearchRec;
  begin
    if Depth > 48 then
      Exit;
    if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile or faDirectory, sr) = 0 then
    begin
      repeat
        if (sr.Name = '.') or (sr.Name = '..') then
          Continue;
        if (sr.Attr and faSymLink{%H-}) <> 0 then
          Continue;
        if (sr.Attr and faDirectory) <> 0 then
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
  if DirectoryExists(Dir) then
    Walk(Dir, 0);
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
  Target := r;
end;
{$ENDIF}

function ZaloPlaceName(const Kind: string): string;
begin
  if Kind = 'data' then
    Result := _('Dữ liệu Zalo (tin nhắn, ảnh, bộ đệm)')
  else if Kind = 'local' then
    Result := _('Bộ đệm cục bộ')
  else if Kind = 'received' then
    Result := _('Tệp nhận qua Zalo')
  else if Kind = 'zalodata' then
    Result := _('Dữ liệu tài khoản')
  else
    Result := Kind;
end;

function ZaloAccountLabel(const Id: string): string;
begin
  Result := Store.ZaloName(Id);
  if Result = '' then
    Result := Format(_('Tài khoản …%s'), [RightStr(Id, 4)]);
end;

function IsDigits(const S: string): Boolean;
var
  c: Char;
begin
  Result := Length(S) >= 6;
  for c in S do
    if not (c in ['0'..'9']) then
      Exit(False);
end;

procedure AddPlace(var Info: TZaloInfo; const Kind, Dir: string);
var
  p: TZaloPlace;
  i: Integer;
begin
  if (Dir = '') or not DirectoryExists(Dir) then
    Exit;
  for i := 0 to High(Info.Places) do
    if SameText(ExcludeTrailingPathDelimiter(Info.Places[i].Dir), ExcludeTrailingPathDelimiter(Dir)) then
      Exit;
  p := Default(TZaloPlace);
  p.Kind := Kind;
  p.Dir := ExcludeTrailingPathDelimiter(Dir);
  p.IsJunction := LinkTarget(p.Dir, p.Target);
  if p.IsJunction and (p.Target <> '') then
    DirStats(p.Target, p.Bytes, p.Files)
  else
    DirStats(p.Dir, p.Bytes, p.Files);
  SetLength(Info.Places, Length(Info.Places) + 1);
  Info.Places[High(Info.Places)] := p;
  Inc(Info.Total, p.Bytes);
end;

procedure FindAccounts(var Info: TZaloInfo; const Root: string);
var
  sr: TSearchRec;
  a: TZaloAccount;
  i: Integer;
  dup: Boolean;
begin
  if (Root = '') or not DirectoryExists(Root) then
    Exit;
  if FindFirst(IncludeTrailingPathDelimiter(Root) + '*', faDirectory, sr) = 0 then
  begin
    repeat
      if ((sr.Attr and faDirectory) = 0) or not IsDigits(sr.Name) then
        Continue;
      dup := False;
      for i := 0 to High(Info.Accounts) do
        if Info.Accounts[i].Id = sr.Name then
        begin
          dup := True;
          Break;
        end;
      if dup then
        Continue;
      a := Default(TZaloAccount);
      a.Id := sr.Name;
      a.Dir := IncludeTrailingPathDelimiter(Root) + sr.Name;
      a.Changed := FileDateToDateTime(sr.Time);
      DirStats(a.Dir, a.Bytes, a.Files);
      SetLength(Info.Accounts, Length(Info.Accounts) + 1);
      Info.Accounts[High(Info.Accounts)] := a;
    until FindNext(sr) <> 0;
    SysUtils.FindClose(sr);
  end;
end;

function ZaloScan: TZaloInfo;
var
  p: TZaloPlace;
begin
  Result := Default(TZaloInfo);
  {$IFDEF WINDOWS}
  AddPlace(Result, 'data', EnvDir('APPDATA', 'ZaloPC'));
  AddPlace(Result, 'local', EnvDir('LOCALAPPDATA', 'ZaloPC'));
  AddPlace(Result, 'zalodata', EnvDir('APPDATA', 'ZaloData'));
  AddPlace(Result, 'received', EnvDir('USERPROFILE', 'Documents\Zalo Received Files'));
  Result.Installed := (Length(Result.Places) > 0) or FileExists(EnvDir('LOCALAPPDATA', 'Programs\Zalo\Zalo.exe'));
  Result.Running := ProcessRunning(ZALO_EXE);
  for p in Result.Places do
    if p.IsJunction and (p.Target <> '') then
      FindAccounts(Result, p.Target)
    else
      FindAccounts(Result, p.Dir);
  {$ELSE}
  {$IFDEF DARWIN}
  AddPlace(Result, 'data', HomeDir + '/Library/Application Support/ZaloPC');
  AddPlace(Result, 'zalodata', HomeDir + '/Library/Application Support/ZaloData');
  AddPlace(Result, 'received', HomeDir + '/Documents/Zalo Received Files');
  Result.Installed := (Length(Result.Places) > 0) or DirectoryExists('/Applications/Zalo.app');
  Result.Running := ProcessRunning('Zalo');
  for p in Result.Places do
    FindAccounts(Result, p.Dir);
  {$ENDIF}
  {$ENDIF}
end;

{ ---------- chuyển dữ liệu (junction) ---------- }

function MovesFile: string;
begin
  Result := DataDir + 'zalo-moves.tsv';
end;

function CopyTree(const Src, Dst: string; OnProgress: TMoveProgress; var Done: Int64; Total: Int64;
  out Err: string): Boolean;
var
  sr: TSearchRec;
  s, d: string;
  fs, fd: TFileStream;
begin
  Result := True;
  Err := '';
  if not ForceDirectories(Dst) then
  begin
    Err := Format(_('Không tạo được thư mục %s'), [Dst]);
    Exit(False);
  end;
  if FindFirst(IncludeTrailingPathDelimiter(Src) + '*', faAnyFile or faDirectory, sr) = 0 then
  begin
    try
      repeat
        if (sr.Name = '.') or (sr.Name = '..') then
          Continue;
        s := IncludeTrailingPathDelimiter(Src) + sr.Name;
        d := IncludeTrailingPathDelimiter(Dst) + sr.Name;
        if (sr.Attr and faSymLink{%H-}) <> 0 then
          Continue;
        if (sr.Attr and faDirectory) <> 0 then
        begin
          if not CopyTree(s, d, OnProgress, Done, Total, Err) then
            Exit(False);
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
  if FindFirst(IncludeTrailingPathDelimiter(Dir) + '*', faAnyFile or faDirectory, sr) = 0 then
  begin
    repeat
      if (sr.Name = '.') or (sr.Name = '..') then
        Continue;
      p := IncludeTrailingPathDelimiter(Dir) + sr.Name;
      if ((sr.Attr and faDirectory) <> 0) and ((sr.Attr and faSymLink{%H-}) = 0) then
        KillTreeDir(p)
      else if (sr.Attr and faDirectory) <> 0 then
        SysUtils.RemoveDir(p)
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

{$IFNDEF WINDOWS}
function FpSymlinkHelper(const Target, Link: string): Boolean;
var
  o: string;
begin
  Result := RunCapture('ln', ['-s', Target, Link], o, 10000) = 0;
end;
{$ENDIF}

function MakeJunction(const Link, Target: string; out Err: string): Boolean;
var
  o: string;
begin
  Err := '';
  {$IFDEF WINDOWS}
  Result := (RunCapture(EnvUtf8('COMSPEC'), ['/c', 'mklink', '/J', Link, Target], o, 30000) = 0) and
    DirectoryExists(Link);
  {$ELSE}
  Result := FpSymlinkHelper(Target, Link);
  o := '';
  {$ENDIF}
  if not Result then
    Err := Trim(o);
end;

function ZaloMove(const Src, DestRoot: string; OnProgress: TMoveProgress; out Err: string): Boolean;
var
  src0, dst, old, t: string;
  b1, b2, total, freeB, tot: Int64;
  f1, f2: Integer;
  done: Int64;
  sl: TStringList;
begin
  Result := False;
  Err := '';
  src0 := ExcludeTrailingPathDelimiter(Src);
  {$IFNDEF WINDOWS}
  Err := _('Chuyển dữ liệu Zalo hiện chỉ hỗ trợ Windows.');
  Exit;
  {$ENDIF}
  if ProcessRunning(ZALO_EXE) then
  begin
    Err := _('Hãy thoát hẳn Zalo (cả biểu tượng ở khay hệ thống) rồi thử lại.');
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
  if SameText(ExtractFileDrive(src0), ExtractFileDrive(DestRoot)) then
  begin
    Err := _('Hãy chọn thư mục ở ổ đĩa khác ổ hiện tại.');
    Exit;
  end;
  dst := IncludeTrailingPathDelimiter(DestRoot) + ExtractFileName(src0);
  if DirectoryExists(dst) then
  begin
    Err := Format(_('Đã có thư mục %s – chọn chỗ khác hoặc đổi tên thư mục đó.'), [dst]);
    Exit;
  end;
  DirStats(src0, total, f1);
  ForceDirectories(DestRoot);
  freeB := DiskFreeOf(DestRoot, tot);
  if (freeB >= 0) and (freeB < total + 512 * 1024 * 1024) then
  begin
    Err := Format(_('Ổ đích còn trống %s, cần ít nhất %s.'), [HumanBytes(freeB), HumanBytes(total + 512 * 1024 * 1024)]);
    Exit;
  end;
  // 1. chép
  done := 0;
  if not CopyTree(src0, dst, OnProgress, done, total, Err) then
  begin
    KillTreeDir(dst);
    Exit;
  end;
  // 2. kiểm tra
  DirStats(dst, b2, f2);
  b1 := total;
  if (b1 <> b2) or (f1 <> f2) then
  begin
    KillTreeDir(dst);
    Err := Format(_('Bản chép không khớp (%d/%d tệp) – đã huỷ, dữ liệu cũ vẫn nguyên.'), [f2, f1]);
    Exit;
  end;
  // 3. đổi tên bản cũ → tạo junction → xoá bản cũ
  old := src0 + '.tck-old';
  if not SysUtils.RenameFile(src0, old) then
  begin
    KillTreeDir(dst);
    Err := _('Thư mục Zalo đang bị khoá (Zalo hoặc phần mềm khác đang mở) – đã huỷ.');
    Exit;
  end;
  if not MakeJunction(src0, dst, Err) then
  begin
    SysUtils.RenameFile(old, src0);
    KillTreeDir(dst);
    if Err = '' then
      Err := _('Không tạo được liên kết thư mục – đã trả lại như cũ.');
    Exit;
  end;
  KillTreeDir(old);
  sl := TStringList.Create;
  try
    if FileExists(MovesFile) then
      sl.LoadFromFile(MovesFile);
    sl.Add(src0 + #9 + dst + #9 + FormatDateTime('yyyy-mm-dd hh:nn', Now) + #9 + IntToStr(total));
    sl.SaveToFile(MovesFile);
  finally
    sl.Free;
  end;
  Result := True;
end;

function ZaloUnmove(const Src: string; OnProgress: TMoveProgress; out Err: string): Boolean;
var
  src0, t, tmp: string;
  total, done: Int64;
  f: Integer;
begin
  Result := False;
  Err := '';
  src0 := ExcludeTrailingPathDelimiter(Src);
  if ProcessRunning(ZALO_EXE) then
  begin
    Err := _('Hãy thoát hẳn Zalo (cả biểu tượng ở khay hệ thống) rồi thử lại.');
    Exit;
  end;
  if not LinkTarget(src0, t) or (t = '') then
  begin
    Err := _('Thư mục này chưa được chuyển.');
    Exit;
  end;
  DirStats(t, total, f);
  tmp := src0 + '.tck-back';
  done := 0;
  if not CopyTree(t, tmp, OnProgress, done, total, Err) then
  begin
    KillTreeDir(tmp);
    Exit;
  end;
  // bỏ junction (RemoveDir trên junction chỉ xoá liên kết, không đụng dữ liệu đích)
  if not SysUtils.RemoveDir(src0) then
  begin
    KillTreeDir(tmp);
    Err := _('Không gỡ được liên kết thư mục.');
    Exit;
  end;
  if not SysUtils.RenameFile(tmp, src0) then
  begin
    MakeJunction(src0, t, Err);
    Err := _('Không đổi tên được – đã giữ nguyên liên kết.');
    Exit;
  end;
  KillTreeDir(t);
  Result := True;
end;

end.
