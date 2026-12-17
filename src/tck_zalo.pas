{ tCleanKit – Zalo PC: tìm thư mục dữ liệu, các tài khoản đã đăng nhập trên máy (thư mục con tên là dãy số), dung lượng
  từng phần (bộ đệm · tệp nhận · dữ liệu tài khoản), chuyển dữ liệu Zalo sang ổ khác bằng junction (mklink /J) có
  kiểm tra và hoàn tác. Nhãn tài khoản do người dùng tự đặt (Store.ZaloNames) – dữ liệu cá nhân, chỉ lưu trên máy.
  Đường dẫn Zalo PC tổng hợp từ tài liệu công khai, chưa kiểm chứng trên mọi phiên bản – xem docs/thuat-ngu.md.
  Không phụ thuộc LCL. Chuyển dữ liệu: chỉ Windows. }
unit tck_zalo;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tck_relocate;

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
    Kind: string;        // 'data' | 'local' | 'received' | 'zalodata' | 'storage' (vị trí lưu trữ Zalo đã đổi) | 'download' (thư mục lưu tệp tải về) | 'extra' (người dùng thêm)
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

  TMoveProgress = tck_relocate.TMoveProgress;

{ đọc thông tin Zalo (đo dung lượng – có thể mất vài giây) }
function ZaloScan: TZaloInfo;
function ZaloPlaceName(const Kind: string): string;
{ thư mục Zalo ngoài chỗ mặc định: vị trí lưu trữ đã đổi (Quản lý dữ liệu › Vị trí lưu trữ), thư mục lưu tệp tải về – tìm trong
  tệp cấu hình của Zalo (đường dẫn có chữ "zalo") và ở gốc / cấp 1 các ổ cứng – cộng thư mục người dùng tự thêm (Settings.ZaloDirs).
  Kind = 'storage' | 'download' | 'extra'. Lưu tạm 5 phút. }
function ZaloExtraDirs(out Kinds: TStringArray): TStringArray;
procedure ZaloResetCache;
{ tên hiển thị tài khoản: nhãn người dùng đặt, hoặc "Tài khoản …1234" }
function ZaloAccountLabel(const Id: string): string;
{ chuyển thư mục Src sang DestRoot\<tên> rồi tạo junction ở chỗ cũ. Zalo phải đóng. Đủ chỗ trống. Kiểm tra số tệp &
  dung lượng trước khi xoá bản cũ. Ghi DataDir/zalo-moves.tsv để hoàn tác. }
function ZaloMove(const Src, DestRoot: string; OnProgress: TMoveProgress; out Err: string): Boolean;
{ đưa dữ liệu về chỗ cũ (bỏ junction) }
function ZaloUnmove(const Src: string; OnProgress: TMoveProgress; out Err: string): Boolean;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  StrUtils, Math, SyncObjs, tck_sys, tck_i18n, tck_rules, tck_scan, tck_model;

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
  else if Kind = 'storage' then
    Result := _('Vị trí lưu trữ Zalo (ổ khác)')
  else if Kind = 'download' then
    Result := _('Thư mục lưu tệp tải về')
  else if Kind = 'extra' then
    Result := _('Thư mục Zalo bạn thêm')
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
    if SameText(ExcludeTrailingPathDelimiter(Info.Places[i].Dir), ExcludeTrailingPathDelimiter(Dir)) or
      AnsiStartsText(IncludeTrailingPathDelimiter(Info.Places[i].Dir), IncludeTrailingPathDelimiter(Dir)) or
      AnsiStartsText(IncludeTrailingPathDelimiter(Dir), IncludeTrailingPathDelimiter(Info.Places[i].Dir)) or
      (Info.Places[i].IsJunction and SameText(ExcludeTrailingPathDelimiter(Info.Places[i].Target), ExcludeTrailingPathDelimiter(Dir))) then
      Exit;   // trùng / lồng nhau (VD junction đã trỏ tới đây) – không đếm hai lần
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

procedure FindAccounts(var Info: TZaloInfo; const Root: string; Depth: Integer = 0);
var
  sr: TSearchRec;
  a: TZaloAccount;
  i: Integer;
  dup: Boolean;
  subs: TStringArray;
  x: string;
begin
  if (Root = '') or not DirectoryExists(Root) then
    Exit;
  subs := nil;
  if FindFirst(IncludeTrailingPathDelimiter(Root) + '*', faDirectory, sr) = 0 then
  begin
    repeat
      if ((sr.Attr and faDirectory) = 0) or (sr.Name = '.') or (sr.Name = '..') or IsLinkEntry(sr.Attr) then
        Continue;
      if not IsDigits(sr.Name) then
      begin
        // bản Zalo mới có thể để thư mục tài khoản sâu hơn một cấp
        if Depth = 0 then
        begin
          SetLength(subs, Length(subs) + 1);
          subs[High(subs)] := IncludeTrailingPathDelimiter(Root) + sr.Name;
        end;
        Continue;
      end;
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
  for x in subs do
    FindAccounts(Info, x, Depth + 1);
end;

{ ---------- thư mục Zalo ngoài chỗ mặc định ---------- }

var
  GExtraAt: TDateTime = 0;
  GExtra, GExtraKinds: TStringArray;
  GExtraLock: SyncObjs.TCriticalSection;

procedure ZaloResetCache;
begin
  GExtraLock.Enter;
  GExtraAt := 0;
  GExtraLock.Leave;
end;

function KindOfDir(const D: string): string;
var
  l: string;
begin
  l := LowerCase(D);
  if (Pos('received', l) > 0) or (Pos('download', l) > 0) or (Pos('tải về', l) > 0) then   {noi18n}
    Result := 'download'
  else
    Result := 'storage';
end;

{ bỏ thư mục mặc định / hệ thống – chỉ lấy chỗ "ngoài" }
function IsDefaultArea(const D: string): Boolean;
var
  l, x: string;
begin
  l := LowerCase(IncludeTrailingPathDelimiter(D));
  Result := False;
  for x in [EnvUtf8('APPDATA'), EnvUtf8('LOCALAPPDATA'), EnvUtf8('PROGRAMFILES'), EnvUtf8('PROGRAMFILES(X86)'),
    EnvUtf8('WINDIR'), EnvUtf8('USERPROFILE') + PathDelim + 'Documents' + PathDelim + 'Zalo Received Files'] do   {noi18n}
    if (x <> '') and AnsiStartsStr(LowerCase(IncludeTrailingPathDelimiter(x)), l) then
      Exit(True);
end;

{ "E:\ZaloData\123\a.jpg" → "E:\ZaloData" (thư mục đầu tiên có chữ zalo, phải tồn tại) }
function ZaloRootOf(P: string): string;
var
  parts: TStringArray;
  i: Integer;
  acc: string;
begin
  Result := '';
  P := StringReplace(StringReplace(P, '\\', '\', [rfReplaceAll]), '/', '\', [rfReplaceAll]);
  {$IFNDEF WINDOWS}
  Exit;
  {$ENDIF}
  parts := P.Split(['\']);
  if (Length(parts) < 2) or (Length(parts[0]) <> 2) then
    Exit;
  acc := UpperCase(parts[0]);
  for i := 1 to High(parts) do
  begin
    if parts[i] = '' then
      Break;
    acc := acc + '\' + parts[i];
    if Pos('zalo', LowerCase(parts[i])) > 0 then
    begin
      if DirectoryExists(acc) then
        Result := acc;
      Exit;
    end;
  end;
end;

procedure AddCand(var L, K: TStringArray; const D, Kind: string);
var
  i: Integer;
begin
  if (D = '') or IsDefaultArea(D) then
    Exit;
  for i := 0 to High(L) do
    if SameText(L[i], D) or AnsiStartsText(IncludeTrailingPathDelimiter(L[i]), IncludeTrailingPathDelimiter(D)) then
      Exit;
  for i := High(L) downto 0 do   // D chứa mục đã có → thay bằng D
    if AnsiStartsText(IncludeTrailingPathDelimiter(D), IncludeTrailingPathDelimiter(L[i])) then
    begin
      L[i] := D;
      K[i] := Kind;
      Exit;
    end;
  SetLength(L, Length(L) + 1);
  L[High(L)] := D;
  SetLength(K, Length(K) + 1);
  K[High(K)] := Kind;
end;

{ tìm "X:\..." trong nội dung tệp cấu hình (JSON có \\ hoặc /, chuỗi UTF-16 – bỏ byte 0) }
procedure PathsInText(const S: string; var L, K: TStringArray);
var
  i, j: Integer;
  p, r: string;
begin
  i := 2;
  while i < Length(S) - 2 do
  begin
    if (S[i] = ':') and (S[i + 1] in ['\', '/']) and (UpCase(S[i - 1]) in ['A'..'Z']) and
      ((i = 2) or not (S[i - 2] in ['A'..'Z', 'a'..'z', '0'..'9'])) then
    begin
      j := i + 1;
      while (j <= Length(S)) and (j - i < 400) and not (S[j] in [#0..#31, '"', '<', '>', '|', '*', '?', '''']) do
        Inc(j);
      p := Copy(S, i - 1, j - i + 1);
      if Pos('zalo', LowerCase(p)) > 0 then
      begin
        r := ZaloRootOf(p);
        if r <> '' then
          AddCand(L, K, r, KindOfDir(r));
      end;
      i := j;
    end
    else
      Inc(i);
  end;
end;

procedure ScanConfig(const Root: string; Depth: Integer; var L, K: TStringArray; var Budget: Int64; var Files: Integer);
var
  sr: TSearchRec;
  ext, n, txt, t0: string;
  fs: TFileStream;
  c: Char;
begin
  if (Depth > 5) or (Budget <= 0) or (Files > 3000) or not DirectoryExists(Root) then
    Exit;
  if FindFirst(IncludeTrailingPathDelimiter(Root) + '*', faAnyFile or faDirectory or faSymLink{%H-}, sr) <> 0 then
    Exit;
  repeat
    if (sr.Name = '.') or (sr.Name = '..') or IsLinkEntry(sr.Attr) then
      Continue;
    n := LowerCase(sr.Name);
    if (sr.Attr and faDirectory) <> 0 then
    begin
      // bỏ thư mục ảnh / video / bộ đệm – chỉ tìm tệp cấu hình
      if (n = 'cache') or (n = 'code cache') or (n = 'gpucache') or (n = 'pictures') or (n = 'videos') or (n = 'files') or
        (n = 'images') or (n = 'image') or (n = 'video') or (n = 'file') or (n = 'zalo received files') or (n = 'crashpad') then
        Continue;
      ScanConfig(IncludeTrailingPathDelimiter(Root) + sr.Name, Depth + 1, L, K, Budget, Files);
      Continue;
    end;
    ext := LowerCase(ExtractFileExt(sr.Name));
    if (sr.Size > 2 * 1024 * 1024) or not ((ext = '') or (ext = '.json') or (ext = '.ini') or (ext = '.cfg') or
      (ext = '.conf') or (ext = '.txt') or (ext = '.xml') or (ext = '.dat') or (ext = '.ldb') or (ext = '.log') or
      (ext = '.config') or (ext = '.setting') or (ext = '.settings')) then
      Continue;
    Inc(Files);
    Dec(Budget, sr.Size);
    txt := '';
    try
      fs := TFileStream.Create(IncludeTrailingPathDelimiter(Root) + sr.Name, fmOpenRead or fmShareDenyNone);
      try
        SetLength(txt, fs.Size);
        if fs.Size > 0 then
          fs.ReadBuffer(txt[1], fs.Size);
      finally
        fs.Free;
      end;
    except
      txt := '';
    end;
    if txt = '' then
      Continue;
    PathsInText(txt, L, K);
    if Pos(#0, txt) > 0 then
    begin
      t0 := '';
      for c in txt do
        if c <> #0 then
          t0 := t0 + c;
      PathsInText(t0, L, K);
    end;
  until (Budget <= 0) or (FindNext(sr) <> 0);
  SysUtils.FindClose(sr);
end;

{$IFDEF WINDOWS}
procedure ScanDrives(var L, K: TStringArray);
const
  NAMES: array[0..3] of string = ('ZaloData', 'ZaloPC', 'Zalo Received Files', 'Zalo');   {noi18n}
var
  d: Char;
  root, x, n: string;
  sr: TSearchRec;
begin
  for d := 'C' to 'Z' do
  begin
    root := d + ':\';
    if GetDriveTypeW(PWideChar(UnicodeString(root))) <> DRIVE_FIXED then
      Continue;
    for n in NAMES do
      if DirectoryExists(root + n) then
        AddCand(L, K, root + n, KindOfDir(n));
    // một cấp: X:\Data\ZaloData, X:\Backup\Zalo Received Files…
    if FindFirst(root + '*', faDirectory, sr) = 0 then
    begin
      repeat
        x := LowerCase(sr.Name);
        if ((sr.Attr and faDirectory) = 0) or (sr.Name = '.') or (sr.Name = '..') or IsLinkEntry(sr.Attr) or
          (x = 'windows') or AnsiStartsStr('program', x) or (x = 'users') or (x = 'recovery') or (x[1] = '$') or
          (x = 'system volume information') or (x = 'perflogs') or (x = 'msocache') then
          Continue;
        for n in NAMES do
          if (n <> 'Zalo') and DirectoryExists(root + sr.Name + '\' + n) then   {noi18n}
            AddCand(L, K, root + sr.Name + '\' + n, KindOfDir(n));
      until FindNext(sr) <> 0;
      SysUtils.FindClose(sr);
    end;
  end;
end;
{$ENDIF}

function ZaloExtraDirs(out Kinds: TStringArray): TStringArray;
var
  budget: Int64;
  files, i: Integer;
  x: string;
begin
  GExtraLock.Enter;
  try
  if (GExtraAt > 0) and (Now - GExtraAt < 5 / 1440) then
  begin
    Kinds := Copy(GExtraKinds);
    Exit(Copy(GExtra));
  end;
  Result := nil;
  Kinds := nil;
  {$IFDEF WINDOWS}
  budget := Int64(40) * 1024 * 1024;
  files := 0;
  for x in [EnvDir('APPDATA', 'ZaloData'), EnvDir('APPDATA', 'ZaloPC'), EnvDir('LOCALAPPDATA', 'ZaloPC'),
    EnvDir('APPDATA', 'Zalo'), EnvDir('LOCALAPPDATA', 'Zalo')] do   {noi18n}
    ScanConfig(x, 0, Result, Kinds, budget, files);
  ScanDrives(Result, Kinds);
  {$ENDIF}
  // thư mục người dùng tự thêm – luôn giữ, kể cả nằm trong chỗ mặc định
  for i := 0 to Store.Settings.ZaloDirs.Count - 1 do
  begin
    x := ExcludeTrailingPathDelimiter(Store.Settings.ZaloDirs[i]);
    if (x <> '') and DirectoryExists(x) then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := x;
      SetLength(Kinds, Length(Kinds) + 1);
      Kinds[High(Kinds)] := 'extra';
    end;
  end;
  GExtra := Copy(Result);
  GExtraKinds := Copy(Kinds);
  GExtraAt := Now;
  finally
    GExtraLock.Leave;
  end;
end;

function RuleZaloExtra(K: TRuleKind): TStringArray;
var
  kinds: TStringArray;
begin
  if K in [rkZaloCache, rkZaloMedia] then
    Result := ZaloExtraDirs(kinds)
  else
    Result := nil;
end;

function ZaloScan: TZaloInfo;
var
  p: TZaloPlace;
  ex, ek: TStringArray;
  i: Integer;
begin
  Result := Default(TZaloInfo);
  ZaloResetCache;
  ex := ZaloExtraDirs(ek);
  {$IFDEF WINDOWS}
  AddPlace(Result, 'data', EnvDir('APPDATA', 'ZaloPC'));
  AddPlace(Result, 'local', EnvDir('LOCALAPPDATA', 'ZaloPC'));
  AddPlace(Result, 'zalodata', EnvDir('APPDATA', 'ZaloData'));
  AddPlace(Result, 'received', EnvDir('USERPROFILE', 'Documents\Zalo Received Files'));
  for i := 0 to High(ex) do
    AddPlace(Result, ek[i], ex[i]);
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
  for i := 0 to High(ex) do
    AddPlace(Result, ek[i], ex[i]);
  Result.Installed := (Length(Result.Places) > 0) or DirectoryExists('/Applications/Zalo.app');
  Result.Running := ProcessRunning('Zalo');
  for p in Result.Places do
    FindAccounts(Result, p.Dir);
  {$ENDIF}
  {$ENDIF}
end;

{ ---------- chuyển dữ liệu (junction) – dùng chung tck_relocate ---------- }

function ZaloMove(const Src, DestRoot: string; OnProgress: TMoveProgress; out Err: string): Boolean;
begin
  {$IFNDEF WINDOWS}
  Err := _('Chuyển dữ liệu Zalo hiện chỉ hỗ trợ Windows.');
  Exit(False);
  {$ENDIF}
  Result := RelocMove(Src, IncludeTrailingPathDelimiter(DestRoot) + ExtractFileName(ExcludeTrailingPathDelimiter(Src)),
    [ZALO_EXE], 'Zalo', 'zalo-moves.tsv', OnProgress, Err);   {noi18n}
end;

function ZaloUnmove(const Src: string; OnProgress: TMoveProgress; out Err: string): Boolean;
begin
  Result := RelocBack(Src, [ZALO_EXE], 'Zalo', 'zalo-moves.tsv', OnProgress, Err);   {noi18n}
end;

initialization
  GExtraLock := SyncObjs.TCriticalSection.Create;
  RuleExtraPaths := @RuleZaloExtra;

finalization
  GExtraLock.Free;

end.
