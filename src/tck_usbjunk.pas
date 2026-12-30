{ tCleanKit – Dọn USB / thẻ nhớ: tệp rác hệ điều hành tự tạo trên ổ rời (.DS_Store, ._* AppleDouble, Thumbs.db,
  .Trashes / .Spotlight-V100 / .fseventsd… của macOS ở gốc ổ).
  Quét CHỈ ĐỌC, không đi theo symlink / junction; dọn = UsbJunkScan → quy tắc nội bộ USBJUNK_RULE (mức 0) qua tck_clean.
  Không đụng System Volume Information, $RECYCLE.BIN, .Trash-*, desktop.ini, .directory, .tck-quarantine. Không phụ thuộc LCL. }
unit tck_usbjunk;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tck_scan;

const
  USBJUNK_RULE = 'tck.usbjunk';   {noi18n}

{ ổ rời / thẻ nhớ đang gắn: Windows DRIVE_REMOVABLE + ổ cứng USB / SD (IOCTL bus type, trừ ổ hệ thống);
  Linux /media/$USER/*, /run/media/$USER/* (chỉ điểm gắn thật); macOS /Volumes/* trừ ổ khởi động }
function RemovableRoots: TStringArray;
{ quét chỉ đọc Root (thư mục bất kỳ cũng được); Cancel có thể nil.
  Kết quả: TRuleResult của USBJUNK_RULE, Bases = [Root] }
function UsbJunkScan(const Root: string; Cancel: PBoolean): TRuleResult;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  {$IFDEF UNIX}BaseUnix,{$ENDIF}
  tck_sys, tck_rules, tck_relocate, tck_model;

const
  APPLEDOUBLE_MAX = 4 * 1024 * 1024;
  JUNK_FILES: array[0..3] of string = ('.DS_Store', 'Thumbs.db', 'ehthumbs.db', 'ehthumbs_vista.db');   {noi18n}
  { thư mục macOS tạo ở gốc ổ – mọi thứ bên trong là rác }
  JUNK_DIRS: array[0..4] of string = ('.Trashes', '.Spotlight-V100', '.fseventsd', '.TemporaryItems',
    '.DocumentRevisions-V100');   {noi18n}
  { không bao giờ vào / đụng }
  KEEP_DIRS: array[0..2] of string = ('System Volume Information', '$RECYCLE.BIN', '.tck-quarantine');   {noi18n}

function InList(const N: string; const L: array of string): Boolean;
var
  x: string;
begin
  for x in L do
    if SameText(N, x) then
      Exit(True);
  Result := False;
end;

{ gốc ổ hệ thống – không dọn thư mục kiểu .Spotlight-V100 ở đó (chỉ tệp lẻ) }
function IsSystemRoot(const Root: string): Boolean;
var
  r: string;
begin
  r := ExcludeTrailingPathDelimiter(Root);
  {$IFDEF WINDOWS}
  Result := SameText(r, ExcludeTrailingPathDelimiter(EnvUtf8('SystemDrive')));
  {$ELSE}
  Result := (r = '') or (r = '/System/Volumes/Data');   {noi18n}
  {$ENDIF}
end;

function Excluded(const P: string): Boolean;
begin
  Result := (Store <> nil) and (Store.Settings <> nil) and IsExcluded(P, Store.Settings.Excludes);
end;

function UsbJunkScan(const Root: string; Cancel: PBoolean): TRuleResult;
var
  res: TRuleResult;

  function Stopped: Boolean;
  begin
    Result := (Cancel <> nil) and Cancel^;
  end;

  { AllJunk: đang ở trong thư mục rác (.Trashes…) – nhận mọi tệp }
  procedure Walk(const D: string; Depth: Integer; AllJunk: Boolean);
  var
    sr: TSearchRec;
    p: string;
    isDir: Boolean;
  begin
    if (Depth > 64) or Stopped then
      Exit;
    if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile or faDirectory or faSymLink{%H-}, sr) = 0 then
    begin
      repeat
        if (sr.Name = '.') or (sr.Name = '..') then
          Continue;
        p := IncludeTrailingPathDelimiter(D) + sr.Name;
        // không đi theo liên kết (Unix: mọi symlink; Windows: thư mục reparse), tôn trọng danh sách loại trừ
        if IsLinkEntry(sr.Attr) or Excluded(p) then
          Continue;
        isDir := (sr.Attr and faDirectory) <> 0;
        if isDir then
        begin
          if InList(sr.Name, KEEP_DIRS) or SameText(Copy(sr.Name, 1, 7), '.Trash-') then   {noi18n}
            Continue;   // thùng rác Windows / freedesktop: tệp người dùng đã bỏ – không đụng
          if AllJunk then
            Walk(p, Depth + 1, True)
          else
            Walk(p, Depth + 1, (Depth = 0) and InList(sr.Name, JUNK_DIRS) and not IsSystemRoot(Root));
        end
        else if AllJunk or InList(sr.Name, JUNK_FILES) or
          ((Length(sr.Name) > 2) and (Copy(sr.Name, 1, 2) = '._') and (sr.Size <= APPLEDOUBLE_MAX)) then
          res.AddFile(p, sr.Size);
      until (FindNext(sr) <> 0) or Stopped;
      SysUtils.FindClose(sr);
    end;
  end;

var
  r: string;
begin
  res := TRuleResult.Create(RuleIndex(USBJUNK_RULE));
  Result := res;
  r := ExcludeTrailingPathDelimiter(Root);
  {$IFDEF WINDOWS}
  if (Length(r) = 2) and (r[2] = ':') then
    r := r + PathDelim;   // gốc ổ "E:" → "E:\"
  {$ELSE}
  if r = '' then
    r := PathDelim;
  {$ENDIF}
  SetLength(res.Bases, 1);
  res.Bases[0] := r;
  if DirectoryExists(r) and not Excluded(r) then
    Walk(r, 0, False);
  res.Available := res.Count > 0;
  res.Selected := True;
end;

procedure Push(var A: TStringArray; const S: string);
begin
  SetLength(A, Length(A) + 1);
  A[High(A)] := S;
end;

{$IFDEF WINDOWS}
const
  IOCTL_STORAGE_QUERY_PROPERTY = $2D1400;
  BUS_USB = 7;
  BUS_SD = 12;
  BUS_MMC = 13;

{ ổ cứng gắn qua USB / SD (Windows báo DRIVE_FIXED) }
function UsbBus(const Letter: Char): Boolean;
var
  h: THandle;
  q: array[0..11] of Byte;          // STORAGE_PROPERTY_QUERY: PropertyId=0, QueryType=0
  d: array[0..1023] of Byte;        // STORAGE_DEVICE_DESCRIPTOR
  got: DWORD;
  bus: DWORD;
  dev: UnicodeString;
begin
  Result := False;
  dev := UnicodeString('\\.\' + Letter + ':');   {noi18n}
  h := CreateFileW(PWideChar(dev), 0, FILE_SHARE_READ or FILE_SHARE_WRITE, nil, OPEN_EXISTING, 0, 0);
  if h = INVALID_HANDLE_VALUE then
    Exit;
  try
    FillChar(q, SizeOf(q), 0);
    FillChar(d, SizeOf(d), 0);
    got := 0;
    if DeviceIoControl(h, IOCTL_STORAGE_QUERY_PROPERTY, @q, SizeOf(q), @d, SizeOf(d), got, nil) and (got >= 32) then
    begin
      Move(d[28], bus, 4);
      Result := (bus = BUS_USB) or (bus = BUS_SD) or (bus = BUS_MMC);
    end;
  finally
    CloseHandle(h);
  end;
end;

function RemovableRoots: TStringArray;
var
  mask: DWORD;
  i: Integer;
  root, sys: string;
  t: UINT;
  old: UINT;
begin
  Result := nil;
  sys := UpperCase(Copy(EnvUtf8('SystemDrive'), 1, 1));
  old := SetErrorMode(SEM_FAILCRITICALERRORS);   // ổ thẻ không có thẻ: không hiện hộp thoại lỗi
  try
    mask := GetLogicalDrives;
    for i := 0 to 25 do
      if (mask and (DWORD(1) shl i)) <> 0 then
      begin
        root := Chr(Ord('A') + i) + ':\';
        t := GetDriveTypeW(PWideChar(UnicodeString(root)));
        if ((t = DRIVE_REMOVABLE) or ((t = DRIVE_FIXED) and (Chr(Ord('A') + i) <> sys) and UsbBus(Chr(Ord('A') + i))))
          and DirectoryExists(root) then
          Push(Result, root);
      end;
  finally
    SetErrorMode(old);
  end;
end;
{$ELSE}

function DevOf(const P: string; out Dev: QWord): Boolean;
var
  st: Stat;
begin
  Result := fpLStat(PChar(P), st) = 0;
  Dev := 0;
  if Result then
    Dev := st.st_dev;
end;

{ thư mục con thật (không phải liên kết) là điểm gắn: khác thiết bị với thư mục cha }
procedure AddMounts(var A: TStringArray; const Parent: string; SkipDev: QWord);
var
  sr: TSearchRec;
  p: string;
  pd, d: QWord;
begin
  if not DirectoryExists(Parent) or not DevOf(Parent, pd) then
    Exit;
  if FindFirst(IncludeTrailingPathDelimiter(Parent) + '*', faAnyFile or faDirectory or faSymLink{%H-}, sr) = 0 then
  begin
    repeat
      if (sr.Name = '.') or (sr.Name = '..') or ((sr.Attr and faSymLink{%H-}) <> 0) or
        ((sr.Attr and faDirectory) = 0) then
        Continue;
      p := IncludeTrailingPathDelimiter(Parent) + sr.Name;
      if DevOf(p, d) and (d <> pd) and (d <> SkipDev) then
        Push(A, p);
    until FindNext(sr) <> 0;
    FindClose(sr);
  end;
end;

function RemovableRoots: TStringArray;
var
  u: string;
  rootDev: QWord;
begin
  Result := nil;
  if not DevOf('/', rootDev) then
    rootDev := 0;
  {$IFDEF DARWIN}
  AddMounts(Result, '/Volumes', rootDev);   {noi18n}
  {$ELSE}
  u := EnvUtf8('USER');
  if u = '' then
    u := EnvUtf8('LOGNAME');
  if u <> '' then
  begin
    AddMounts(Result, '/media/' + u, rootDev);   {noi18n}
    AddMounts(Result, '/run/media/' + u, rootDev);   {noi18n}
  end;
  {$ENDIF}
end;
{$ENDIF}

end.
