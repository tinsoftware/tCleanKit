{ tCleanKit – Dung lượng › Nén (chỉ Windows, ổ NTFS):
  • Nén hệ điều hành (Compact OS) – compact.exe /CompactOS:always | never (cần quyền quản trị, 10–30 phút).
  • Nén thư mục – nén trong suốt của Windows (WOF: XPRESS 4K / 8K / 16K, LZX), cùng cơ chế với
    compact /c /exe:<thuật toán>. Tệp vẫn đọc như thường, không đổi nội dung; ứng dụng ghi lại tệp thì tệp tự bỏ nén.
    Hợp với thư mục ít ghi: game, chương trình, SDK. Không xoá gì – "hoàn tác" là giải nén (Giải nén thư mục).
  Gọi wofutil.dll nạp động (Windows 10 trở lên); thư mục Windows dùng Compact OS, không nén tay.
  Tệp đang mở / không ghi được thì bỏ qua và đếm. Tệp đã nén sẵn (zip, ảnh, video…) và tệp < 8 KB bỏ qua – nén không lợi.
  Không phụ thuộc LCL. }
unit tck_compact;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tck_relocate;

type
  TCompactAlgo = (caXpress4K, caXpress8K, caXpress16K, caLzx);

  TCompactStats = record
    Files: Integer;      // số tệp đã xét
    Done: Integer;       // đã nén / giải nén
    Skipped: Integer;    // bỏ qua (đang mở, không có quyền, không lợi)
    Already: Integer;    // đã nén từ trước
    Size: Int64;         // tổng kích thước
    OnDisk: Int64;       // kích thước trên đĩa
    Cancelled: Boolean;
  end;

  TCompactPlace = record
    Name: string;        // tên hiển thị (đã dịch)
    Dir: string;
    Admin: Boolean;      // cần quyền quản trị
  end;
  TCompactPlaces = array of TCompactPlace;

const
  COMPACT_ALGO_IDS: array[TCompactAlgo] of string = ('xpress4k', 'xpress8k', 'xpress16k', 'lzx');   {noi18n}

{ máy hỗ trợ nén WOF (Windows 10+ có wofutil.dll) }
function CompactSupported: Boolean;
function CompactAlgoName(A: TCompactAlgo): string;
function CompactAlgoOf(const Id: string; Def: TCompactAlgo): TCompactAlgo;
{ thư mục được phép nén: ổ NTFS, không phải gốc ổ / thư mục Windows. '' = được, khác = lý do }
function CompactRefuse(const Dir: string): string;
{ các thư mục gợi ý có trên máy }
function CompactPlaces: TCompactPlaces;
{ đo: kích thước, kích thước trên đĩa, số tệp đã nén }
function CompactMeasure(const Dir: string; Cancel: PBoolean): TCompactStats;
{ nén / giải nén cả thư mục (đệ quy, không đi theo liên kết) }
function CompactDir(const Dir: string; Algo: TCompactAlgo; OnProgress: TMoveProgress; Cancel: PBoolean): TCompactStats;
function UncompactDir(const Dir: string; OnProgress: TMoveProgress; Cancel: PBoolean): TCompactStats;
{ Compact OS: 1 = đang bật, 0 = tắt, -1 = không rõ / không hỗ trợ (đoán theo vài tệp hệ thống đã nén WOF chưa) }
function CompactOsState: Integer;
{ bật / tắt Compact OS bằng compact.exe (cần quyền quản trị; có thể mất 10–30 phút). Output: lời của compact.exe }
function CompactOsSet(Enable: Boolean; out Output: string): Boolean;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  StrUtils, tck_sys, tck_i18n, tck_rules, tck_model;

const
  SKIP_EXT = '.zip.7z.rar.gz.tgz.xz.bz2.zst.cab.msi.jpg.jpeg.png.webp.gif.heic.avif.mp4.mkv.avi.mov.webm.m4v.mp3.aac.ogg.'
    + 'opus.flac.m4a.wma.wmv.vhd.vhdx.vmdk.iso.esd.wim.gguf.br.lz4.pak.';   {noi18n}
  MIN_SIZE = 8 * 1024;

function CompactAlgoName(A: TCompactAlgo): string;
begin
  case A of
    caXpress4K: Result := _('XPRESS 4K – nhanh nhất');
    caXpress8K: Result := _('XPRESS 8K – khuyên dùng');
    caXpress16K: Result := _('XPRESS 16K');
  else
    Result := _('LZX – nén nhiều nhất');
  end;
end;

function CompactAlgoOf(const Id: string; Def: TCompactAlgo): TCompactAlgo;
var
  a: TCompactAlgo;
begin
  for a := Low(TCompactAlgo) to High(TCompactAlgo) do
    if SameText(COMPACT_ALGO_IDS[a], Id) then
      Exit(a);
  Result := Def;
end;

function SkipByExt(const FN: string): Boolean;
var
  e: string;
begin
  e := LowerCase(ExtractFileExt(FN));
  Result := (e <> '') and (Pos(e + '.', SKIP_EXT) > 0);
end;

{$IFDEF WINDOWS}
const
  WOF_PROVIDER_FILE = 2;
  FSCTL_DELETE_EXTERNAL_BACKING = $00090314;
  ALGO_CODE: array[TCompactAlgo] of ULONG = (0, 2, 3, 1);   // XPRESS4K, XPRESS8K, XPRESS16K, LZX

type
  TWofFileInfo = record
    Algorithm: ULONG;
    Flags: ULONG;
  end;
  TWofSetFileDataLocation = function(FileHandle: THandle; Provider: ULONG; ExternalFileInfo: Pointer;
    Length: ULONG): HRESULT; stdcall;
  TWofIsExternalFile = function(FilePath: PWideChar; IsExternalFile: PBOOL; Provider: PULONG;
    ExternalFileInfo: Pointer; BufferLength: PULONG): HRESULT; stdcall;

var
  WofLib: HMODULE = 0;
  WofTried: Boolean = False;
  WofSet: TWofSetFileDataLocation = nil;
  WofIs: TWofIsExternalFile = nil;

function GetCompressedFileSizeW(lpFileName: PWideChar; lpFileSizeHigh: PDWORD): DWORD; stdcall; external 'kernel32.dll';

procedure LoadWof;
begin
  if WofTried then
    Exit;
  WofTried := True;
  WofLib := LoadLibraryW('wofutil.dll');
  if WofLib <> 0 then
  begin
    Pointer(WofSet) := GetProcAddress(WofLib, 'WofSetFileDataLocation');
    Pointer(WofIs) := GetProcAddress(WofLib, 'WofIsExternalFile');
  end;
end;

function OnDiskSize(const FN: string; Logical: Int64): Int64;
var
  lo, hi: DWORD;
begin
  hi := 0;
  lo := GetCompressedFileSizeW(PWideChar(UnicodeString(FN)), @hi);
  if (lo = INVALID_FILE_SIZE) and (GetLastError <> NO_ERROR) then
    Exit(Logical);
  Result := (Int64(hi) shl 32) or lo;
end;

function IsWofFile(const FN: string): Boolean;
var
  ext: BOOL;
  prov, len: ULONG;
  info: TWofFileInfo;
begin
  Result := False;
  LoadWof;
  if not Assigned(WofIs) then
    Exit;
  ext := False;
  prov := 0;
  len := SizeOf(info);
  if Succeeded(WofIs(PWideChar(UnicodeString(FN)), @ext, @prov, @info, @len)) then
    Result := ext and (prov = WOF_PROVIDER_FILE);
end;

function OpenFor(const FN: string; Write: Boolean): THandle;
var
  acc: DWORD;
begin
  acc := GENERIC_READ;
  if Write then
    acc := acc or GENERIC_WRITE;
  Result := CreateFileW(PWideChar(UnicodeString(FN)), acc, FILE_SHARE_READ, nil, OPEN_EXISTING,
    FILE_FLAG_SEQUENTIAL_SCAN, 0);
end;

function WofCompressFile(const FN: string; Algo: TCompactAlgo): Boolean;
var
  h: THandle;
  info: TWofFileInfo;
  w: Boolean;
begin
  Result := False;
  LoadWof;
  if not Assigned(WofSet) then
    Exit;
  info.Algorithm := ALGO_CODE[Algo];
  info.Flags := 0;
  for w in [False, True] do
  begin
    h := OpenFor(FN, w);
    if h = INVALID_HANDLE_VALUE then
      Continue;
    try
      if Succeeded(WofSet(h, WOF_PROVIDER_FILE, @info, SizeOf(info))) then
        Exit(True);
    finally
      CloseHandle(h);
    end;
  end;
end;

function WofUncompressFile(const FN: string): Boolean;
var
  h: THandle;
  ret: DWORD;
begin
  h := OpenFor(FN, True);
  if h = INVALID_HANDLE_VALUE then
    Exit(False);
  try
    ret := 0;
    Result := DeviceIoControl(h, FSCTL_DELETE_EXTERNAL_BACKING, nil, 0, nil, 0, ret, nil);
  finally
    CloseHandle(h);
  end;
end;

function VolumeFs(const Dir: string): string;
var
  root: UnicodeString;
  fs: array[0..63] of WideChar;
  serial, maxlen, flags: DWORD;
begin
  Result := '';
  root := UnicodeString(IncludeTrailingPathDelimiter(ExtractFileDrive(ExpandFileName(Dir))));
  if GetVolumeInformationW(PWideChar(root), nil, 0, @serial, maxlen, flags, @fs[0], Length(fs)) then
    Result := UTF8Encode(UnicodeString(PWideChar(@fs[0])));
end;
{$ENDIF}

function CompactSupported: Boolean;
begin
  {$IFDEF WINDOWS}
  LoadWof;
  Result := Assigned(WofSet) and Assigned(WofIs);
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

function CompactRefuse(const Dir: string): string;
var
  d, w: string;
begin
  Result := '';
  {$IFNDEF WINDOWS}
  Exit(_('Nén thư mục chỉ có trên Windows (ổ NTFS).'));
  {$ENDIF}
  if not CompactSupported then
    Exit(_('Cần Windows 10 trở lên.'));
  d := ExcludeTrailingPathDelimiter(ExpandFileName(Dir));
  if not DirectoryExists(d) then
    Exit(Format(_('Không thấy thư mục %s'), [d]));
  if Length(d) <= 3 then
    Exit(_('Không nén cả ổ đĩa – hãy chọn thư mục cụ thể.'));
  w := ExcludeTrailingPathDelimiter(EnvUtf8('WINDIR'));
  if (w <> '') and (SameText(d, w) or AnsiStartsText(IncludeTrailingPathDelimiter(w), d + PathDelim)) then
    Exit(_('Thư mục Windows: dùng Nén hệ điều hành (Compact OS) thay vì nén tay.'));
  {$IFDEF WINDOWS}
  if not SameText(VolumeFs(d), 'NTFS') then   {noi18n}
    Exit(_('Chỉ nén được trên ổ NTFS.'));
  {$ENDIF}
end;

function CompactPlaces: TCompactPlaces;

  procedure Add(const Name, Path: string; Admin: Boolean);
  var
    ex: TStringArray;
    p: TCompactPlace;
  begin
    ex := ExpandRulePath(Path);
    if (Length(ex) = 0) or (ex[0] = '') or not DirectoryExists(ex[0]) then
      Exit;
    p.Name := Name;
    p.Dir := ExcludeTrailingPathDelimiter(ex[0]);
    p.Admin := Admin;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := p;
  end;

begin
  Result := nil;
  {$IFDEF WINDOWS}
  Add(_('Game Steam'), '%PROGRAMFILES(X86)%\Steam\steamapps\common', True);   {noi18n}
  Add(_('Game Epic Games'), '%PROGRAMFILES%\Epic Games', True);   {noi18n}
  Add(_('Ứng dụng cài cho riêng bạn'), '%LOCALAPPDATA%\Programs', False);   {noi18n}
  Add(_('Android SDK'), '%LOCALAPPDATA%\Android\Sdk', False);   {noi18n}
  Add(_('Chương trình (64-bit)'), '%PROGRAMFILES%', True);   {noi18n}
  Add(_('Chương trình (32-bit)'), '%PROGRAMFILES(X86)%', True);   {noi18n}
  {$ENDIF}
end;

type
  TFileAct = function(const FN: string; Size: Int64; var St: TCompactStats): Boolean;

procedure WalkDir(const Dir: string; var St: TCompactStats; Act: TFileAct; Algo: TCompactAlgo;
  OnProgress: TMoveProgress; Cancel: PBoolean; var Done: Int64; Total: Int64);
var
  sr: TSearchRec;
  p: string;
begin
  if FindFirst(IncludeTrailingPathDelimiter(Dir) + '*', faAnyFile or faSymLink{%H-}, sr) = 0 then
  begin
    try
      repeat
        if (Cancel <> nil) and Cancel^ then
        begin
          St.Cancelled := True;
          Exit;
        end;
        // thư mục reparse (junction / symlink) không đi vào; tệp reparse thường chính là tệp đã nén WOF – vẫn xét
        if (sr.Name = '.') or (sr.Name = '..') or
          (((sr.Attr and faSymLink{%H-}) <> 0) and ((sr.Attr and faDirectory) <> 0)) then
          Continue;
        p := IncludeTrailingPathDelimiter(Dir) + sr.Name;
        if (sr.Attr and faDirectory) <> 0 then
          WalkDir(p, St, Act, Algo, OnProgress, Cancel, Done, Total)
        else
        begin
          Inc(St.Files);
          Inc(St.Size, sr.Size);
          Act(p, sr.Size, St);
          Inc(Done, sr.Size);
          if Assigned(OnProgress) then
            OnProgress(p, Done, Total);
        end;
      until FindNext(sr) <> 0;
    finally
      SysUtils.FindClose(sr);
    end;
  end;
end;

var
  CurAlgo: TCompactAlgo;   // thuật toán cho ActCompact (WalkDir chạy từng lượt một – CompactDir gọi ở một luồng)

function ActMeasure(const FN: string; Size: Int64; var St: TCompactStats): Boolean;
begin
  Result := True;
  {$IFDEF WINDOWS}
  if IsWofFile(FN) then
    Inc(St.Already);
  Inc(St.OnDisk, OnDiskSize(FN, Size));
  {$ELSE}
  Inc(St.OnDisk, Size);
  {$ENDIF}
end;

function ActCompact(const FN: string; Size: Int64; var St: TCompactStats): Boolean;
begin
  Result := False;
  {$IFDEF WINDOWS}
  if IsWofFile(FN) then
    Inc(St.Already)
  else if (Size < MIN_SIZE) or SkipByExt(FN) then
    Inc(St.Skipped)
  else if WofCompressFile(FN, CurAlgo) then
  begin
    Inc(St.Done);
    Result := True;
  end
  else
    Inc(St.Skipped);
  Inc(St.OnDisk, OnDiskSize(FN, Size));
  {$ENDIF}
end;

function ActUncompact(const FN: string; Size: Int64; var St: TCompactStats): Boolean;
begin
  Result := False;
  {$IFDEF WINDOWS}
  if IsWofFile(FN) then
  begin
    if WofUncompressFile(FN) then
    begin
      Inc(St.Done);
      Result := True;
    end
    else
      Inc(St.Skipped);
  end;
  Inc(St.OnDisk, OnDiskSize(FN, Size));
  {$ENDIF}
end;

function CompactMeasure(const Dir: string; Cancel: PBoolean): TCompactStats;
var
  done: Int64;
begin
  Result := Default(TCompactStats);
  done := 0;
  if DirectoryExists(Dir) then
    WalkDir(ExcludeTrailingPathDelimiter(Dir), Result, @ActMeasure, caXpress8K, nil, Cancel, done, 0);
end;

function CompactDir(const Dir: string; Algo: TCompactAlgo; OnProgress: TMoveProgress; Cancel: PBoolean): TCompactStats;
var
  done, total: Int64;
  f: Integer;
begin
  Result := Default(TCompactStats);
  if CompactRefuse(Dir) <> '' then
    Exit;
  DirStats(Dir, total, f);
  done := 0;
  CurAlgo := Algo;
  WalkDir(ExcludeTrailingPathDelimiter(Dir), Result, @ActCompact, Algo, OnProgress, Cancel, done, total);
  AuditLog('compact', Dir + ' ' + COMPACT_ALGO_IDS[Algo] + ' ' + IntToStr(Result.Done));   {noi18n}
end;

function UncompactDir(const Dir: string; OnProgress: TMoveProgress; Cancel: PBoolean): TCompactStats;
var
  done, total: Int64;
  f: Integer;
begin
  Result := Default(TCompactStats);
  if not DirectoryExists(Dir) then
    Exit;
  DirStats(Dir, total, f);
  done := 0;
  WalkDir(ExcludeTrailingPathDelimiter(Dir), Result, @ActUncompact, caXpress8K, OnProgress, Cancel, done, total);
  AuditLog('uncompact', Dir + ' ' + IntToStr(Result.Done));   {noi18n}
end;

function CompactOsState: Integer;
{$IFDEF WINDOWS}
const
  PROBES: array[0..2] of string = ('explorer.exe', 'System32\shell32.dll', 'System32\mmc.exe');   {noi18n}
var
  w, p: string;
  seen: Boolean;
begin
  Result := -1;
  if not CompactSupported then
    Exit;
  w := IncludeTrailingPathDelimiter(EnvUtf8('WINDIR'));
  seen := False;
  for p in PROBES do
    if FileExists(w + p) then
    begin
      seen := True;
      if IsWofFile(w + p) then
        Exit(1);
    end;
  if seen then
    Result := 0;
end;
{$ELSE}
begin
  Result := -1;
end;
{$ENDIF}

function CompactOsSet(Enable: Boolean; out Output: string): Boolean;
var
  exe: string;
begin
  Output := '';
  {$IFDEF WINDOWS}
  exe := IncludeTrailingPathDelimiter(EnvUtf8('WINDIR')) + 'System32\compact.exe';   {noi18n}
  Result := RunCapture(exe, [IfThen(Enable, '/CompactOS:always', '/CompactOS:never')], Output,   {noi18n}
    3 * 60 * 60 * 1000) = 0;
  AuditLog('compactos', IfThen(Enable, 'always', 'never') + ' ' + BoolToStr(Result, True));   {noi18n}
  {$ELSE}
  exe := '';
  Result := False;
  {$ENDIF}
  Output := Trim(Output + exe);
end;

end.
