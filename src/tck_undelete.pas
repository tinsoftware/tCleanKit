{ tCleanKit – Lịch sử › Tìm tệp đã xoá (bị xoá ngoài tCleanKit: Shift+Delete, đã làm trống Thùng rác…). tCleanKit KHÔNG tự quét
  ổ để cứu tệp – trang này chỉ dẫn theo thứ tự các cách chính thức và mở đúng công cụ:
  Thùng rác → Thùng rác đám mây (OneDrive / Google Drive) → Phiên bản trước (File History, Shadow Copy – hộp Thuộc tính của thư mục;
  Time Machine trên macOS) → Windows File Recovery (winfr, công cụ miễn phí của Microsoft – tCleanKit dựng câu lệnh, chạy trong cửa sổ
  dòng lệnh có quyền quản trị để người dùng thấy và trả lời từng bước). Báo trước loại ổ: SSD có TRIM thì tệp đã xoá gần như không
  lấy lại được (nói thật, không hứa quá). Chỉ đọc – không ghi gì lên ổ cần cứu. Không phụ thuộc LCL. }
unit tck_undelete;

{$mode objfpc}{$H+}

interface

uses
  SysUtils;

type
  TDriveKind = (dkUnknown, dkSsd, dkHdd);

{ loại ổ chứa Path; TrimOn = 1 bật · 0 tắt · -1 không rõ }
function DriveKindOf(const Path: string; out TrimOn: Integer): TDriveKind;
{ ổ / gốc chứa Path: "C:\" (Windows) hoặc điểm gắn (Linux / macOS) }
function DriveRootOf(const Path: string): string;
function OpenRecycleBinUi: Boolean;
{ Windows: hộp Thuộc tính của thư mục, thẻ "Phiên bản trước" (Shadow Copy / File History) · macOS: Time Machine }
function OpenPreviousVersions(const Dir: string): Boolean;
{ Windows: Lịch sử tệp (File History) trong Control Panel }
function OpenFileHistory: Boolean;
{ đường dẫn winfr.exe ('' = chưa cài – mở trang Microsoft Store WinfrStoreUrl) }
function WinfrPath: string;
function WinfrStoreUrl: string;
{ câu lệnh winfr (để hiện cho người dùng xem trước) – '' và Err khi không hợp lệ:
  SrcDrive "C:", DstDir ở ổ KHÁC, Extensive = chế độ /extensive (ổ đã format, FAT / exFAT, xoá lâu), Filter = /n (VD *.docx, \Users\An\Documents\) }
function WinfrCommand(const SrcDrive, DstDir, Filter: string; Extensive: Boolean; out Err: string): string;
{ chạy câu lệnh winfr trong cửa sổ dòng lệnh có quyền quản trị (UAC hỏi) – người dùng thấy tiến độ, trả lời y/n của winfr }
function RunWinfr(const Cmd: string): Boolean;

implementation

uses
  {$IFDEF WINDOWS}Windows, ShellApi,{$ENDIF}
  Classes, StrUtils, {$IFNDEF WINDOWS}Process,{$ENDIF} tck_sys, tck_i18n;

function DriveRootOf(const Path: string): string;
{$IFNDEF WINDOWS}
var
  o: string;
  sl: TStringList;
{$ENDIF}
begin
  {$IFDEF WINDOWS}
  Result := ExtractFileDrive(ExpandFileName(Path));
  if Result <> '' then
    Result := IncludeTrailingPathDelimiter(Result);
  {$ELSE}
  Result := '/';
  // --output=target: điểm gắn có dấu cách ("/media/u/My Disk") vẫn đủ
  if RunCapture('df', ['--output=target', Path], o, 5000) = 0 then   {noi18n}
  begin
    sl := TStringList.Create;
    try
      sl.Text := o;
      if sl.Count >= 2 then
        Result := Trim(sl[1]);
    finally
      sl.Free;
    end;
  end;
  {$ENDIF}
end;

{$IFDEF WINDOWS}
const
  IOCTL_STORAGE_QUERY_PROPERTY = $2D1400;

type
  TStoragePropertyQuery = record
    PropertyId: DWORD;
    QueryType: DWORD;
    Extra: array[0..0] of Byte;
  end;
  TBoolDescriptor = record
    Version, Size: DWORD;
    Value: ByteBool;   // DEVICE_SEEK_PENALTY_DESCRIPTOR.IncursSeekPenalty / DEVICE_TRIM_DESCRIPTOR.TrimEnabled
  end;

{ không cần quyền quản trị: mở ổ với quyền truy cập 0 chỉ để hỏi thuộc tính }
function QueryBool(const Drive: string; PropId: DWORD; out V: Boolean): Boolean;
var
  h: THandle;
  q: TStoragePropertyQuery;
  d: TBoolDescriptor;
  got: DWORD;
begin
  Result := False;
  V := False;
  h := CreateFileW(PWideChar(UnicodeString('\\.\' + Copy(Drive, 1, 2))), 0, FILE_SHARE_READ or FILE_SHARE_WRITE, nil,
    OPEN_EXISTING, 0, 0);
  if h = INVALID_HANDLE_VALUE then
    Exit;
  try
    FillChar(q, SizeOf(q), 0);
    q.PropertyId := PropId;
    FillChar(d, SizeOf(d), 0);
    got := 0;
    if DeviceIoControl(h, IOCTL_STORAGE_QUERY_PROPERTY, @q, SizeOf(q), @d, SizeOf(d), got, nil) and (got >= 9) then
    begin
      V := d.Value;
      Result := True;
    end;
  finally
    CloseHandle(h);
  end;
end;

function DriveKindOf(const Path: string; out TrimOn: Integer): TDriveKind;
var
  d: string;
  seek, tr: Boolean;
begin
  Result := dkUnknown;
  TrimOn := -1;
  d := DriveRootOf(Path);
  if Length(d) < 2 then
    Exit;
  if QueryBool(d, 7, seek) then   // StorageDeviceSeekPenaltyProperty
    if seek then
      Result := dkHdd
    else
      Result := dkSsd;
  if QueryBool(d, 8, tr) then     // StorageDeviceTrimProperty
    TrimOn := Ord(tr);
end;
{$ELSE}
function DriveKindOf(const Path: string; out TrimOn: Integer): TDriveKind;
var
  o, src: string;
  sl: TStringList;
  f: TStringArray;
begin
  Result := dkUnknown;
  TrimOn := -1;
  {$IFDEF DARWIN}
  // macOS: máy Mac đời mới đều SSD có TRIM; "diskutil info /" có "Solid State: Yes"
  if (RunCapture('diskutil', ['info', DriveRootOf(Path)], o, 8000) = 0) and (Pos('Solid State:', o) > 0) then   {noi18n}
    if Pos('Yes', Copy(o, Pos('Solid State:', o), 40)) > 0 then   {noi18n}
    begin
      Result := dkSsd;
      TrimOn := 1;
    end
    else
      Result := dkHdd;
  {$ELSE}
  // Linux: lsblk ROTA (1 = đĩa quay) + DISC-GRAN (khác 0 = hỗ trợ TRIM) của thiết bị chứa đường dẫn
  if RunCapture('df', ['-P', Path], o, 5000) <> 0 then   {noi18n}
    Exit;
  sl := TStringList.Create;
  try
    sl.Text := o;
    if sl.Count < 2 then
      Exit;
    src := Copy(sl[1], 1, Pos(' ', sl[1]) - 1);
  finally
    sl.Free;
  end;
  if (src = '') or (src[1] <> '/') then
    Exit;
  if RunCapture('lsblk', ['-nsdo', 'ROTA,DISC-GRAN', src], o, 5000) <> 0 then   {noi18n}
    Exit;
  sl := TStringList.Create;
  try
    sl.Text := o;
    if sl.Count = 0 then
      Exit;
    f := Trim(sl[sl.Count - 1]).Split([' '], TStringSplitOptions.ExcludeEmpty);   // -s: dòng cuối = đĩa vật lý
    if Length(f) >= 1 then
      if f[0] = '1' then
        Result := dkHdd
      else
        Result := dkSsd;
    if Length(f) >= 2 then
      TrimOn := Ord((f[1] <> '0') and (f[1] <> '0B'));   {noi18n}
  finally
    sl.Free;
  end;
  {$ENDIF}
end;
{$ENDIF}

function Launch(const Exe: string; const Args: array of string): Boolean;
{$IFNDEF WINDOWS}
var
  p: TProcess;
  a: string;
{$ENDIF}
begin
  {$IFDEF WINDOWS}
  if Length(Args) > 0 then
    Result := ShellExecuteW(0, 'open', PWideChar(UnicodeString(Exe)), PWideChar(UnicodeString(Args[0])), nil, SW_SHOWNORMAL) > 32
  else
    Result := ShellExecuteW(0, 'open', PWideChar(UnicodeString(Exe)), nil, nil, SW_SHOWNORMAL) > 32;
  {$ELSE}
  p := TProcess.Create(nil);
  try
    p.Executable := Exe;
    for a in Args do
      p.Parameters.Add(a);
    try
      p.Execute;   // không chờ – công cụ hệ thống tự chạy tiếp
      Result := True;
    except
      Result := False;
    end;
  finally
    p.Free;
  end;
  {$ENDIF}
end;

function OpenRecycleBinUi: Boolean;
begin
  {$IFDEF WINDOWS}
  Result := Launch('explorer.exe', ['shell:RecycleBinFolder']);   {noi18n}
  {$ELSE}
  {$IFDEF DARWIN}
  Result := Launch('open', [IncludeTrailingPathDelimiter(GetUserDir) + '.Trash']);   {noi18n}
  {$ELSE}
  Result := Launch('xdg-open', ['trash:///']);   {noi18n}
  {$ENDIF}
  {$ENDIF}
end;

{$IFDEF WINDOWS}
type
  TSHObjectProperties = function(hwnd: HWND; shopObjectType: DWORD; pszObjectName, pszPropertyPage: PWideChar): BOOL; stdcall;
{$ENDIF}

function OpenPreviousVersions(const Dir: string): Boolean;
{$IFDEF WINDOWS}
var
  lib: HMODULE;
  fn: TSHObjectProperties;
{$ENDIF}
begin
  Result := False;
  {$IFDEF WINDOWS}
  // SHOP_FILEPATH = 2; tên thẻ "Previous Versions" chỉ khớp Windows tiếng Anh – Windows tiếng khác mở hộp Thuộc tính, người dùng chọn thẻ
  lib := LoadLibrary('shell32.dll');
  if lib = 0 then
    Exit;
  Pointer(fn) := GetProcAddress(lib, 'SHObjectProperties');
  if Assigned(fn) then
    Result := fn(0, 2, PWideChar(UnicodeString(ExcludeTrailingPathDelimiter(Dir) + IfThen(Length(Dir) <= 3, '\', ''))),
      'Previous Versions');   {noi18n}
  {$ELSE}
  {$IFDEF DARWIN}
  Result := Launch('open', ['-a', 'Time Machine']);   {noi18n}
  {$ENDIF}
  if Dir = '' then;
  {$ENDIF}
end;

function OpenFileHistory: Boolean;
begin
  {$IFDEF WINDOWS}
  Result := Launch('control.exe', ['/name Microsoft.FileHistory']);   {noi18n}
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

function WinfrPath: string;
begin
  Result := '';
  {$IFDEF WINDOWS}
  // cài từ Microsoft Store → bí danh chạy ở %LOCALAPPDATA%\Microsoft\WindowsApps
  Result := IncludeTrailingPathDelimiter(SysUtils.GetEnvironmentVariable('LOCALAPPDATA')) + 'Microsoft\WindowsApps\winfr.exe';   {noi18n}
  if not FileExists(Result) then
    Result := FindTool('winfr');   {noi18n}
  {$ENDIF}
end;

function WinfrStoreUrl: string;
begin
  Result := 'ms-windows-store://pdp/?ProductId=9N26S50LN705';   {noi18n}
end;

function WinfrCommand(const SrcDrive, DstDir, Filter: string; Extensive: Boolean; out Err: string): string;
var
  src, dst, flt, exe: string;
begin
  Result := '';
  Err := '';
  src := UpperCase(Copy(Trim(SrcDrive), 1, 2));
  dst := ExcludeTrailingPathDelimiter(Trim(DstDir));
  if (Length(dst) = 2) and (dst[2] = ':') then
    dst := dst + '\';   // gốc ổ "E:\" là thư mục nhận hợp lệ
  flt := Trim(Filter);
  if (Length(src) <> 2) or not (src[1] in ['A'..'Z']) or (src[2] <> ':') then
    Err := _('Chọn ổ có tệp bị xoá.')
  else if dst = '' then
    Err := _('Chọn thư mục nhận tệp khôi phục.')
  else if SameText(Copy(dst, 1, 2), src) or SameText(Copy(ExpandFileName(dst), 1, 2), src) then
    Err := _('Thư mục nhận phải ở ổ KHÁC ổ cần cứu – ghi vào chính ổ đó có thể đè mất tệp đang cần lấy lại.')
  else if (Length(dst) < 3) or (dst[2] <> ':') then
    Err := _('Thư mục nhận phải là đường dẫn đầy đủ, VD E:\Khoi-phuc.')
  else if (Pos('"', dst) > 0) or (Pos('%', dst) > 0) or (Pos('^', dst) > 0) or (Pos('"', flt) > 0) or (Pos('&', flt) > 0) or (Pos('|', flt) > 0) or (Pos('<', flt) > 0) or
    (Pos('>', flt) > 0) or (Pos('^', flt) > 0) or (Pos('%', flt) > 0) then
    Err := _('Đường dẫn / mẫu tên có ký tự không dùng được (" & | < > ^ %).');
  if Err <> '' then
    Exit;
  // dấu \ ngay trước " đóng bị Windows hiểu là \" (nháy thường) → nhân đôi: "E:\" → "E:\\", "\Users\An\" → "\Users\An\\"
  if dst[Length(dst)] = '\' then
    dst := dst + '\';
  if (flt <> '') and (flt[Length(flt)] = '\') then
    flt := flt + '\';
  // đường dẫn đầy đủ của winfr: cửa sổ quản trị chạy bằng tài khoản quản trị khác (UAC hỏi mật khẩu) không thấy bí danh WindowsApps của người dùng
  exe := WinfrPath;
  if exe = '' then
    exe := 'winfr';   {noi18n}
  Result := IfThen(Pos(' ', exe) > 0, '"' + exe + '"', exe) + ' ' + src + ' "' + dst + '" ' + IfThen(Extensive, '/extensive', '/regular');   {noi18n}
  if flt <> '' then
    Result := Result + ' /n "' + flt + '"';   {noi18n}
end;

function RunWinfr(const Cmd: string): Boolean;
begin
  Result := False;
  {$IFDEF WINDOWS}
  if Cmd = '' then
    Exit;
  // cmd /k: cửa sổ ở lại sau khi xong để đọc kết quả; winfr tự hỏi "Continue? (y/n)"
  Result := ShellExecuteW(0, 'runas', 'cmd.exe', PWideChar(UnicodeString('/k ' + Cmd)), nil, SW_SHOWNORMAL) > 32;   {noi18n}
  {$ELSE}
  if Cmd = '' then;
  {$ENDIF}
end;

end.
