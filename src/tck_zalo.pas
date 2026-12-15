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

  TMoveProgress = tck_relocate.TMoveProgress;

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

end.
