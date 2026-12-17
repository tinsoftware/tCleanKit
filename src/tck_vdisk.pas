unit tck_vdisk;

{ Dung lượng › Thu gọn ổ ảo: ổ ảo .vhdx của WSL 2 và Docker Desktop chỉ phình ra, không tự co lại khi xoá dữ liệu bên trong.
  Cách chính thức của Microsoft: tắt WSL (wsl --shutdown) rồi diskpart › select vdisk · attach vdisk readonly · compact vdisk ·
  detach vdisk. Không xoá dữ liệu – chỉ trả lại phần trống cho ổ thật. Cần quyền quản trị; chỉ chạy khi người dùng bấm.
  Danh sách: bản phân phối WSL đăng ký trong HKCU\...\Lxss (BasePath + VhdFileName) + thư mục ổ ảo của Docker Desktop. Chỉ Windows. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TVDisk = record
    Name: string;        // "WSL · Ubuntu" / "Docker Desktop"
    Path: string;        // đường dẫn đầy đủ tệp .vhdx
    Bytes: Int64;        // kích thước tệp hiện tại
  end;
  TVDisks = array of TVDisk;

{ ổ ảo WSL 2 / Docker Desktop có trên máy (Windows; nơi khác: rỗng) }
function VDiskList: TVDisks;
{ ứng dụng phải thoát trước khi thu gọn (đang chạy) – '' nếu không có }
function VDiskBlockers: string;
{ thu gọn một ổ ảo: wsl --shutdown → diskpart compact vdisk. Before / After = kích thước tệp; Log = kết quả diskpart }
function VDiskCompact(const Path: string; out Before, After: Int64; out Log: string): Boolean;

implementation

uses
  {$IFDEF WINDOWS}Registry,{$ENDIF}
  tck_sys, tck_scan;

function SizeOf_(const F: string): Int64;
var
  sr: TSearchRec;
begin
  Result := -1;
  if FindFirst(F, faAnyFile, sr) = 0 then
  begin
    Result := sr.Size;
    SysUtils.FindClose(sr);
  end;
end;

procedure Add(var L: TVDisks; const AName, APath: string);
var
  i: Integer;
  b: Int64;
begin
  b := SizeOf_(APath);
  if b < 0 then
    Exit;
  for i := 0 to High(L) do
    if SameText(L[i].Path, APath) then
      Exit;
  SetLength(L, Length(L) + 1);
  L[High(L)].Name := AName;
  L[High(L)].Path := APath;
  L[High(L)].Bytes := b;
end;

function VDiskList: TVDisks;
{$IFDEF WINDOWS}
const
  LXSS = 'Software\Microsoft\Windows\CurrentVersion\Lxss';   {noi18n}
var
  r: TRegistry;
  keys: TStringList;
  k, base, vhd, nm, la: string;
{$ENDIF}
begin
  Result := nil;
  {$IFDEF WINDOWS}
  r := TRegistry.Create(KEY_READ);
  keys := TStringList.Create;
  try
    r.RootKey := HKEY_CURRENT_USER;
    if r.OpenKeyReadOnly(LXSS) then
    begin
      r.GetKeyNames(keys);
      r.CloseKey;
    end;
    for k in keys do
      if r.OpenKeyReadOnly(LXSS + '\' + k) then
      begin
        nm := '';
        base := '';
        vhd := 'ext4.vhdx';   {noi18n}
        if r.ValueExists('DistributionName') then nm := r.ReadString('DistributionName');   {noi18n}
        if r.ValueExists('BasePath') then base := r.ReadString('BasePath');   {noi18n}
        if r.ValueExists('VhdFileName') then vhd := r.ReadString('VhdFileName');   {noi18n}
        r.CloseKey;
        if Copy(base, 1, 4) = '\\?\' then
          Delete(base, 1, 4);
        if base <> '' then
          Add(Result, 'WSL · ' + nm, IncludeTrailingPathDelimiter(base) + vhd);   {noi18n}
      end;
  finally
    keys.Free;
    r.Free;
  end;
  la := GetEnvironmentVariable('LOCALAPPDATA');   {noi18n}
  if la <> '' then
  begin
    Add(Result, 'Docker Desktop', la + '\Docker\wsl\disk\docker_data.vhdx');   {noi18n}
    Add(Result, 'Docker Desktop', la + '\Docker\wsl\data\ext4.vhdx');   {noi18n}
    Add(Result, 'Docker Desktop', la + '\Docker\wsl\main\ext4.vhdx');   {noi18n}
  end;
  {$ENDIF}
end;

function VDiskBlockers: string;
begin
  Result := RunningOf(['Docker Desktop.exe', 'com.docker.backend.exe']);   {noi18n}
end;

function VDiskCompact(const Path: string; out Before, After: Int64; out Log: string): Boolean;
{$IFDEF WINDOWS}
var
  sc: TStringList;
  fn, o, wsl: string;
  rc: Integer;
{$ENDIF}
begin
  Result := False;
  Before := SizeOf_(Path);
  After := Before;
  Log := '';
  {$IFDEF WINDOWS}
  if (Before < 0) or not SameText(ExtractFileExt(Path), '.vhdx') or (Pos('"', Path) > 0) then
  begin
    Log := 'not a .vhdx file';   {noi18n}
    Exit;
  end;
  wsl := GetEnvironmentVariable('WINDIR') + '\System32\wsl.exe';   {noi18n}
  if FileExists(wsl) then
  begin
    RunCapture(wsl, ['--shutdown'], o, 120000);   {noi18n}
    Log := o;
    Sleep(3000);   // chờ máy ảo WSL tắt hẳn, nhả tệp .vhdx
  end;
  fn := IncludeTrailingPathDelimiter(GetTempDir) + 'tck-compact-vdisk.txt';   {noi18n}
  sc := TStringList.Create;
  try
    sc.Add('select vdisk file="' + Path + '"');   {noi18n}
    sc.Add('attach vdisk readonly');   {noi18n}
    sc.Add('compact vdisk');   {noi18n}
    sc.Add('detach vdisk');   {noi18n}
    sc.Add('exit');   {noi18n}
    sc.SaveToFile(fn);
  finally
    sc.Free;
  end;
  rc := RunCapture(GetEnvironmentVariable('WINDIR') + '\System32\diskpart.exe', ['/s', fn], o, 60 * 60 * 1000);   {noi18n}
  if rc <> 0 then
  begin
    // lỗi giữa chừng: tháo ổ ảo nếu còn gắn (không để lại ổ ảo đang gắn chỉ đọc)
    sc := TStringList.Create;
    try
      sc.Add('select vdisk file="' + Path + '"');   {noi18n}
      sc.Add('detach vdisk');   {noi18n}
      sc.Add('exit');   {noi18n}
      sc.SaveToFile(fn);
    finally
      sc.Free;
    end;
    RunCapture(GetEnvironmentVariable('WINDIR') + '\System32\diskpart.exe', ['/s', fn], wsl, 120000);   {noi18n}
  end;
  SysUtils.DeleteFile(fn);
  Log := Trim(Log + LineEnding + o);
  After := SizeOf_(Path);
  Result := rc = 0;
  {$ELSE}
  Log := 'Windows only';   {noi18n}
  {$ENDIF}
end;

end.
