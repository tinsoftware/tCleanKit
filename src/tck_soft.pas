{ tCleanKit – phần mềm có bản mới: Windows dùng winget, Linux dùng apt (Debian/Ubuntu), macOS dùng Homebrew.
  App chỉ đọc danh sách và gọi đúng trình quản lý gói chính thức để cập nhật – không tự tải bộ cài từ nơi khác.
  Không phụ thuộc LCL. }
unit tck_soft;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TOutdated = record
    Name, Id, Current, Available, Source: string;
  end;
  TOutdatedArray = array of TOutdated;

{ trình quản lý gói dùng được: 'winget' | 'apt' | 'brew' | '' }
function PackageManager: string;
function ListOutdated(out Items: TOutdatedArray; out Err: string): Boolean;
{ lệnh cập nhật một gói (để hiện cho người dùng / chạy) }
function UpgradeCommand(const Id: string; out Exe: string; out Args: TStringArray): Boolean;
function UpgradeOne(const Id: string; out Output: string): Boolean;
{ phân tích đầu ra (tách riêng để kiểm thử) }
function ParseWinget(const S: string): TOutdatedArray;
function ParseApt(const S: string): TOutdatedArray;
function ParseBrew(const S: string): TOutdatedArray;

implementation

uses
  StrUtils, tck_sys, tck_i18n;

function PackageManager: string;
begin
  {$IF defined(WINDOWS)}
  if FindTool('winget') <> '' then
    Exit('winget');
  {$ELSEIF defined(DARWIN)}
  if FindTool('brew') <> '' then
    Exit('brew');
  {$ELSE}
  if FindTool('apt') <> '' then
    Exit('apt');
  {$ENDIF}
  Result := '';
end;

{ dòng cuối sau ký tự \r (winget vẽ thanh tiến độ bằng \r) }
function CleanLine(const S: string): string;
var
  k: Integer;
begin
  Result := S;
  k := RPos(#13, Result);
  if k > 0 then
    Result := Copy(Result, k + 1, MaxInt);
end;

function ParseWinget(const S: string): TOutdatedArray;
var
  sl: TStringList;
  i, h, c: Integer;
  hdr, ln: string;
  cols: array of Integer;
  o: TOutdated;

  function Col(n: Integer): string;
  var
    a, b: Integer;
  begin
    if n > High(cols) then
      Exit('');
    a := cols[n];
    if n < High(cols) then
      b := cols[n + 1]
    else
      b := Length(ln) + 1;
    Result := Trim(Copy(ln, a, b - a));
  end;

begin
  Result := nil;
  sl := TStringList.Create;
  try
    sl.Text := S;
    h := -1;
    for i := 1 to sl.Count - 1 do
      if StartsStr('---', Trim(CleanLine(sl[i]))) then
      begin
        h := i;
        Break;
      end;
    if h < 1 then
      Exit;
    hdr := CleanLine(sl[h - 1]);
    // cột bắt đầu ở mỗi từ đứng sau khoảng trắng (Name Id Version Available Source)
    cols := nil;
    for c := 1 to Length(hdr) do
      if (hdr[c] <> ' ') and ((c = 1) or (hdr[c - 1] = ' ')) then
      begin
        SetLength(cols, Length(cols) + 1);
        cols[High(cols)] := c;
      end;
    if Length(cols) < 4 then
      Exit;
    for i := h + 1 to sl.Count - 1 do
    begin
      ln := CleanLine(sl[i]);
      if (Trim(ln) = '') or (Length(ln) < cols[3]) then
        Continue;
      // dòng tổng kết "3 upgrades available." / "x package(s) have version numbers…"
      if Pos(' ', Trim(Copy(ln, cols[1], cols[2] - cols[1]))) > 0 then
        Continue;
      o := Default(TOutdated);
      o.Name := Col(0);
      o.Id := Col(1);
      o.Current := Col(2);
      o.Available := Col(3);
      o.Source := Col(4);
      if (o.Id = '') or (o.Available = '') then
        Continue;
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := o;
    end;
  finally
    sl.Free;
  end;
end;

function ParseApt(const S: string): TOutdatedArray;
var
  sl: TStringList;
  ln: string;
  p: TStringArray;
  o: TOutdated;
  k: Integer;
begin
  // firefox/jammy-updates 133.0+build1-0ubuntu0.22.04.1 amd64 [upgradable from: 132.0+build1-0ubuntu0.22.04.1]
  Result := nil;
  sl := TStringList.Create;
  try
    sl.Text := S;
    for ln in sl do
    begin
      if Pos('[upgradable from:', ln) = 0 then
        Continue;
      p := ln.Split([' ']);
      if Length(p) < 3 then
        Continue;
      o := Default(TOutdated);
      k := Pos('/', p[0]);
      if k > 0 then
      begin
        o.Id := Copy(p[0], 1, k - 1);
        o.Source := Copy(p[0], k + 1, MaxInt);
      end
      else
        o.Id := p[0];
      o.Name := o.Id;
      o.Available := p[1];
      o.Current := Trim(ReplaceStr(Copy(ln, Pos('[upgradable from:', ln) + 17, MaxInt), ']', ''));
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := o;
    end;
  finally
    sl.Free;
  end;
end;

function ParseBrew(const S: string): TOutdatedArray;
var
  sl: TStringList;
  ln: string;
  o: TOutdated;
  a, b: Integer;
begin
  // git (2.46.0) < 2.47.1     |   firefox (131.0) != 133.0
  Result := nil;
  sl := TStringList.Create;
  try
    sl.Text := S;
    for ln in sl do
    begin
      a := Pos(' (', ln);
      b := Pos(') ', ln);
      if (a = 0) or (b < a) then
        Continue;
      o := Default(TOutdated);
      o.Id := Copy(ln, 1, a - 1);
      o.Name := o.Id;
      o.Current := Copy(ln, a + 2, b - a - 2);
      o.Available := Trim(Copy(ln, b + 2, MaxInt));
      if StartsStr('< ', o.Available) or StartsStr('!= ', o.Available) then
        o.Available := Trim(Copy(o.Available, Pos(' ', o.Available) + 1, MaxInt));
      o.Source := 'brew';
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := o;
    end;
  finally
    sl.Free;
  end;
end;

function ListOutdated(out Items: TOutdatedArray; out Err: string): Boolean;
var
  pm, o: string;
  rc: Integer;
begin
  Items := nil;
  Err := '';
  pm := PackageManager;
  if pm = 'winget' then
  begin
    rc := RunCapture(FindTool('winget'), ['upgrade', '--include-unknown', '--accept-source-agreements',
      '--disable-interactivity'], o, 180000);
    Items := ParseWinget(o);
    Result := (rc = 0) or (Length(Items) > 0) or (Pos('---', o) = 0);
    if not Result then
      Err := Trim(Copy(o, 1, 300));
  end
  else if pm = 'apt' then
  begin
    rc := RunCapture(FindTool('apt'), ['list', '--upgradable'], o, 120000);
    Items := ParseApt(o);
    Result := rc = 0;
    if not Result then
      Err := Trim(Copy(o, 1, 300));
  end
  else if pm = 'brew' then
  begin
    rc := RunCapture(FindTool('brew'), ['outdated', '--verbose'], o, 180000);
    Items := ParseBrew(o);
    Result := rc = 0;
    if not Result then
      Err := Trim(Copy(o, 1, 300));
  end
  else
  begin
    {$IFDEF WINDOWS}
    Err := _('Máy chưa có winget (App Installer) – cài từ Microsoft Store hoặc dùng Windows 10 1809 trở lên.');
    {$ELSE}
    Err := _('Không thấy trình quản lý gói hỗ trợ (apt / Homebrew).');
    {$ENDIF}
    Result := False;
  end;
end;

function UpgradeCommand(const Id: string; out Exe: string; out Args: TStringArray): Boolean;
var
  pm: string;
begin
  Exe := '';
  Args := nil;
  pm := PackageManager;
  Result := (pm <> '') and (Id <> '') and (Pos(' ', Id) = 0);
  if not Result then
    Exit;
  if pm = 'winget' then
  begin
    Exe := FindTool('winget');
    Args := ['upgrade', '--id', Id, '--exact', '--silent', '--accept-package-agreements',
      '--accept-source-agreements', '--disable-interactivity'];
  end
  else if pm = 'apt' then
  begin
    // cần quyền root: pkexec hỏi mật khẩu bằng hộp thoại hệ thống
    Exe := FindTool('pkexec');
    if Exe = '' then
      Exit(False);
    Args := [FindTool('apt-get'), 'install', '--only-upgrade', '-y', Id];
  end
  else if pm = 'brew' then
  begin
    Exe := FindTool('brew');
    Args := ['upgrade', Id];
  end;
end;

function UpgradeOne(const Id: string; out Output: string): Boolean;
var
  exe: string;
  args: TStringArray;
begin
  Output := '';
  if not UpgradeCommand(Id, exe, args) then
    Exit(False);
  Result := RunCapture(exe, args, Output, 30 * 60000) = 0;
end;

end.
