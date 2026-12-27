{ tCleanKit – menu chuột phải "t C l e a n K i t ▸" của trình quản lý tệp (quy tắc chung tKit – skill tkit-link mục 7c,
  bản mẫu tfa_xmenu của tFolderAudit). KHÔNG lệnh nào xoá ngay: mỗi mục chỉ mở tCleanKit đúng thẻ, đã lọc theo ổ / thư mục được
  bấm – xoá vẫn phải xem trước và bấm Dọn trong app (cam kết an toàn).
  - Windows: HKCU\Software\Classes – Drive\shell (ổ đĩa), Directory\shell (thư mục), Directory\Background\shell (nền thư mục đang
    mở, %V); khoá "tCleanKit" có MUIVerb = KitMenuTitle, SubCommands = "" + shell\NNtên\command. Không DLL, không cần quyền quản trị,
    gỡ sạch được. Windows 11: trong "Hiện thêm tuỳ chọn".
  - Linux: Nautilus (~/.local/share/nautilus/scripts/<tiêu đề>/…), Dolphin / KDE (~/.local/share/kio/servicemenus/tcleankit.desktop),
    Nemo (~/.local/share/nemo/actions/tcleankit-*.nemo_action) – chỉ các lệnh dùng được với thư mục.
  Tắt từng lệnh: danh sách mã cách nhau dấu phẩy (Settings.XMenuOff, --explorer-menu on --off <mã,…>). Không phụ thuộc LCL. }
unit tck_xmenu;

{$mode objfpc}{$H+}

interface

uses
  SysUtils;

type
  TXScope = (xsDrive, xsDir, xsBack);   // chuột phải ổ đĩa · thư mục · nền thư mục đang mở
  TXScopes = set of TXScope;

  TXMenuItem = record
    Key: string;       // mã cố định (danh sách tắt) – thứ tự hiện = thứ tự trong XMenuItems
    Caption: string;
    Args: string;      // tham số sau exe; %P = ổ / thư mục được bấm
    Scopes: TXScopes;
    SepBefore: Boolean;
    WinOnly: Boolean;  // chỉ có trên Windows (nén NTFS, Compact OS, Thùng rác ổ…)
  end;
  TXMenuItemArray = array of TXMenuItem;

function XMenuItems: TXMenuItemArray;
function XMenuTitle: string;
{ có hỗ trợ trên hệ điều hành này (Windows · Linux) }
function XMenuSupported: Boolean;
function XMenuInstalled: Boolean;
{ ghi menu; Off = mã các lệnh tắt, cách nhau dấu phẩy – False nếu không ghi được }
function XMenuInstall(const Off: string): Boolean;
function XMenuRemove: Boolean;
{ mở app: đã cài thì ghi lại khi exe dời chỗ (bản portable, Di chuyển…), đổi ngôn ngữ, đổi cấu trúc menu }
procedure XMenuRefresh(const Off: string);

implementation

uses
  {$IFDEF WINDOWS}Windows, Registry,{$ENDIF}
  Classes, StrUtils, tck_brand, tck_i18n, tck_sys, tkit_link;

const
  XKEY = 'tCleanKit';   {noi18n}
  MENU_REV = 1;         // tăng khi đổi thứ tự / cấu trúc menu → máy đã cài tự ghi lại khi mở app

function XMenuTitle: string;
begin
  Result := KitMenuTitle(AppName);
end;

function GuiExe: string; forward;

{ chữ ký của menu đã ghi: exe · ngôn ngữ · cấu trúc · lệnh tắt – khác thì ghi lại (exe dời chỗ, đổi ngôn ngữ, bật / tắt lệnh) }
function MenuSig(const Off: string): string;
begin
  Result := GuiExe + '|' + CurLang + '|' + IntToStr(MENU_REV) + '|' + LowerCase(StringReplace(Off, ' ', '', [rfReplaceAll]));
end;

function XMenuSupported: Boolean;
begin
  {$IF DEFINED(WINDOWS) OR DEFINED(LINUX)}
  Result := True;
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

function XMenuItems: TXMenuItemArray;

  procedure A(const K, C, Args: string; Sc: TXScopes; Sep: Boolean = False; WinOnly: Boolean = False);
  begin
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)].Key := K;
    Result[High(Result)].Caption := C;
    Result[High(Result)].Args := Args;
    Result[High(Result)].Scopes := Sc;
    Result[High(Result)].SepBefore := Sep;
    Result[High(Result)].WinOnly := WinOnly;
  end;

begin
  Result := nil;
  // quét / xem trước → dự án → dung lượng (không xoá gì) → mở app
  A('scan', _('Quét rác trên ổ này'), '--page scan --drive "%P"', [xsDrive], False, True);   {noi18n}
  A('projects', _('Tìm dự án ít dùng ở đây'), '--page projects --root "%P"', [xsDrive, xsDir, xsBack]);   {noi18n}
  A('recycle', _('Dọn Thùng rác…'), '--page recycle --drive "%P"', [xsDrive], False, True);   {noi18n}
  A('appsize', _('Ứng dụng nào đang chiếm dung lượng'), '--page appsize', [xsDrive], True);   {noi18n}
  A('relocate', _('Chuyển dữ liệu ứng dụng sang ổ khác…'), '--page relocate', [xsDrive]);   {noi18n}
  A('compact', _('Nén thư mục này (NTFS)…'), '--page compact --root "%P"', [xsDir, xsBack], True, True);   {noi18n}
  A('compactos', _('Nén Windows (Compact OS)…'), '--page compactos', [xsDrive], False, True);   {noi18n}
  A('open', _('Mở tCleanKit'), '--page clean', [xsDrive, xsDir, xsBack], True);   {noi18n}
end;

function OffList(const Off: string): string;
begin
  Result := ',' + LowerCase(StringReplace(Off, ' ', '', [rfReplaceAll])) + ',';
end;

{ exe giao diện – gọi từ bản dòng lệnh (tCleanKit-cli.exe / tckcli --explorer-menu on) thì trỏ sang bản giao diện cạnh đó }
function GuiExe: string;
var
  g: string;
begin
  Result := ExpandFileName(ParamStr(0));
  if Pos('cli', LowerCase(ExtractFileName(Result))) > 0 then
  begin
    g := ExtractFilePath(Result) + ExeName('tCleanKit');   {noi18n}
    if FileExists(g) then
      Result := g;
  end;
end;

{$IFDEF WINDOWS}
const
  BASES: array[0..2] of string = ('Software\Classes\Drive\shell\', 'Software\Classes\Directory\shell\',
    'Software\Classes\Directory\Background\shell\');
  BASE_SCOPE: array[0..2] of TXScope = (xsDrive, xsDir, xsBack);
  ECF_SEPARATORBEFORE = $20;

function XSHDeleteKeyW(hkey: HKEY; pszSubKey: PWideChar): LONG; stdcall; external 'shlwapi.dll' name 'SHDeleteKeyW';

function XMenuInstalled: Boolean;
var
  r: TRegistry;
begin
  r := TRegistry.Create(KEY_READ);
  try
    r.RootKey := HKEY_CURRENT_USER;
    Result := r.KeyExists(BASES[0] + XKEY) or r.KeyExists(BASES[1] + XKEY);
  finally
    r.Free;
  end;
end;

function XMenuRemove: Boolean;
var
  i: Integer;
begin
  for i := 0 to High(BASES) do
    XSHDeleteKeyW(HKEY_CURRENT_USER, PWideChar(UnicodeString(BASES[i] + XKEY)));
  Result := not XMenuInstalled;
end;

function XMenuInstall(const Off: string): Boolean;
var
  r: TRegistry;
  it: TXMenuItemArray;
  b, i, n: Integer;
  offs, arg, rk, exe: string;
  shown: Boolean;
begin
  Result := True;
  XMenuRemove;   // ghi lại từ đầu – bỏ mục đã tắt / mục cũ
  it := XMenuItems;
  offs := OffList(Off);
  exe := GuiExe;
  r := TRegistry.Create(KEY_ALL_ACCESS);
  try
    r.RootKey := HKEY_CURRENT_USER;
    for b := 0 to High(BASES) do
      try
        if not r.OpenKey(BASES[b] + XKEY, True) then
        begin
          Result := False;
          Continue;
        end;
        r.WriteString('MUIVerb', XMenuTitle);
        r.WriteString('Icon', '"' + exe + '",0');
        r.WriteString('SubCommands', '');
        r.WriteInteger('tckMenuRev', MENU_REV);
        r.WriteString('tckSig', MenuSig(Off));
        r.CloseKey;
        shown := False;
        n := 0;
        for i := 0 to High(it) do
        begin
          if not (BASE_SCOPE[b] in it[i].Scopes) or (Pos(',' + it[i].Key + ',', offs) > 0) then
            Continue;
          Inc(n);
          rk := Format('%.2d', [n]) + it[i].Key;   // Explorer xếp mục con theo tên khoá
          if not r.OpenKey(BASES[b] + XKEY + '\shell\' + rk, True) then
            Continue;
          r.WriteString('MUIVerb', it[i].Caption);
          if it[i].SepBefore and shown then
            r.WriteInteger('CommandFlags', ECF_SEPARATORBEFORE);
          shown := True;
          r.CloseKey;
          // nền thư mục đang mở: %V · ổ / thư mục: %1
          arg := StringReplace(it[i].Args, '%P', IfThen(BASE_SCOPE[b] = xsBack, '%V', '%1'), [rfReplaceAll]);
          if r.OpenKey(BASES[b] + XKEY + '\shell\' + rk + '\command', True) then
          begin
            r.WriteString('', '"' + exe + '" ' + arg);
            r.CloseKey;
          end;
        end;
      except
        Result := False;
      end;
  finally
    r.Free;
  end;
end;

procedure XMenuRefresh(const Off: string);
var
  r: TRegistry;
  sig: string;
begin
  if not XMenuInstalled then
    Exit;
  sig := '';
  r := TRegistry.Create(KEY_READ);
  try
    r.RootKey := HKEY_CURRENT_USER;
    if r.OpenKeyReadOnly(BASES[1] + XKEY) then
    begin
      if r.ValueExists('tckSig') then
        sig := r.ReadString('tckSig');
      r.CloseKey;
    end;
  finally
    r.Free;
  end;
  if sig <> MenuSig(Off) then
    XMenuInstall(Off);
end;
{$ENDIF}

{$IFDEF LINUX}
function DataHome: string;
begin
  Result := GetEnvironmentVariable('XDG_DATA_HOME');
  if Result = '' then
    Result := IncludeTrailingPathDelimiter(GetUserDir) + '.local/share';   {noi18n}
  Result := IncludeTrailingPathDelimiter(Result);
end;

function NautilusDir: string;
begin
  Result := DataHome + 'nautilus/scripts/' + XMenuTitle + '/';   {noi18n}
end;

function DolphinFile: string;
begin
  Result := DataHome + 'kio/servicemenus/tcleankit.desktop';   {noi18n}
end;

function NemoDir: string;
begin
  Result := DataHome + 'nemo/actions/';   {noi18n}
end;

{ Exec của tệp .desktop: đường dẫn trong ngoặc kép (chuẩn freedesktop – không nhận nháy đơn) }
function DQuote(const S: string): string;
begin
  // chuẩn Desktop Entry: trong "…" thoát " ` $ \ bằng \; % viết %% (mã trường); \ của giá trị chuỗi nhân đôi thêm lần nữa
  Result := StringReplace(S, '\', '\\', [rfReplaceAll]);
  Result := StringReplace(Result, '"', '\"', [rfReplaceAll]);
  Result := StringReplace(Result, '`', '\`', [rfReplaceAll]);
  Result := StringReplace(Result, '$', '\$', [rfReplaceAll]);
  Result := StringReplace(Result, '\', '\\', [rfReplaceAll]);
  Result := '"' + StringReplace(Result, '%', '%%', [rfReplaceAll]) + '"';
end;

function ShQuote(const S: string): string;
begin
  Result := '''' + StringReplace(S, '''', '''\''''', [rfReplaceAll]) + '''';
end;

procedure WriteText(const FN, Txt: string);
var
  sl: TStringList;
begin
  ForceDirectories(ExtractFilePath(FN));
  sl := TStringList.Create;
  try
    sl.Text := Txt;
    sl.SaveToFile(FN);
  finally
    sl.Free;
  end;
end;

procedure MakeExec(const FN: string);
var
  o: string;
begin
  RunCapture('chmod', ['755', FN], o, 5000);   {noi18n}
end;

function LinuxItems(const Off: string): TXMenuItemArray;
var
  it: TXMenuItemArray;
  i: Integer;
  offs: string;
begin
  Result := nil;
  it := XMenuItems;
  offs := OffList(Off);
  for i := 0 to High(it) do
    if not it[i].WinOnly and (xsDir in it[i].Scopes) and (Pos(',' + it[i].Key + ',', offs) = 0) then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := it[i];
    end;
end;

function XMenuInstalled: Boolean;
begin
  Result := DirectoryExists(NautilusDir) or FileExists(DolphinFile) or FileExists(NemoDir + 'tcleankit-open.nemo_action');   {noi18n}
end;

function XMenuRemove: Boolean;
var
  sr: TSearchRec;
  d: string;
begin
  d := NautilusDir;
  if FindFirst(d + '*', faAnyFile, sr) = 0 then
  begin
    repeat
      if (sr.Name <> '.') and (sr.Name <> '..') then
        DeleteFile(d + sr.Name);
    until FindNext(sr) <> 0;
    FindClose(sr);
  end;
  RemoveDir(ExcludeTrailingPathDelimiter(d));
  DeleteFile(DolphinFile);
  if FindFirst(NemoDir + 'tcleankit-*.nemo_action', faAnyFile, sr) = 0 then   {noi18n}
  begin
    repeat
      DeleteFile(NemoDir + sr.Name);
    until FindNext(sr) <> 0;
    FindClose(sr);
  end;
  Result := not XMenuInstalled;
end;

function XMenuInstall(const Off: string): Boolean;
var
  it: TXMenuItemArray;
  i: Integer;
  exe, args, fn, dol, acts: string;
begin
  XMenuRemove;
  it := LinuxItems(Off);
  exe := GuiExe;
  dol := '';
  acts := '';
  for i := 0 to High(it) do
  begin
    // Nautilus: tệp script mang tên lệnh; thư mục được chọn ở $1, chuột phải nền thư mục: $NAUTILUS_SCRIPT_CURRENT_URI
    fn := NautilusDir + Format('%d. ', [i + 1]) + it[i].Caption;
    args := StringReplace(it[i].Args, '"%P"', '"$P"', [rfReplaceAll]);
    WriteText(fn, '#!/bin/sh' + LineEnding +   {noi18n}
      '# ' + AppName + ' – ' + it[i].Key + LineEnding +
      // Nautilus chạy script trong thư mục đang mở; mục được chọn là $1 (tên tương đối) – không chọn gì = thư mục đang mở
      'P=$(realpath -- "${1:-.}")' + LineEnding +   {noi18n}
      'exec ' + ShQuote(exe) + ' ' + args + LineEnding);   {noi18n}
    MakeExec(fn);
    // Nemo
    fn := NemoDir + 'tcleankit-' + it[i].Key + '.nemo_action';   {noi18n}
    WriteText(fn, '[Nemo Action]' + LineEnding +   {noi18n}
      'Name=' + XMenuTitle + ': ' + it[i].Caption + LineEnding +   {noi18n}
      'Exec=' + DQuote(exe) + ' ' + StringReplace(it[i].Args, '"%P"', '%F', [rfReplaceAll]) + LineEnding +   {noi18n}
      'Icon-Name=folder' + LineEnding + 'Selection=s' + LineEnding + 'Extensions=dir;' + LineEnding);   {noi18n}
    // Dolphin: một tệp, mỗi lệnh một [Desktop Action]
    acts := acts + IfThen(acts <> '', ';', '') + it[i].Key;
    dol := dol + LineEnding + '[Desktop Action ' + it[i].Key + ']' + LineEnding +   {noi18n}
      'Name=' + it[i].Caption + LineEnding +   {noi18n}
      'Exec=' + DQuote(exe) + ' ' + StringReplace(it[i].Args, '"%P"', '%f', [rfReplaceAll]) + LineEnding;   {noi18n}
  end;
  if acts <> '' then
  begin
    WriteText(DolphinFile, '[Desktop Entry]' + LineEnding + 'Type=Service' + LineEnding +   {noi18n}
      'MimeType=inode/directory;' + LineEnding + 'X-KDE-Submenu=' + XMenuTitle + LineEnding +   {noi18n}
      'X-TCK-Rev=' + IntToStr(MENU_REV) + LineEnding + 'X-TCK-Sig=' + MenuSig(Off) + LineEnding +   {noi18n}
      'Actions=' + acts + ';' + LineEnding + dol);   {noi18n}
    MakeExec(DolphinFile);   // KDE 6 chỉ nhận tệp servicemenu có quyền chạy
  end;
  Result := XMenuInstalled or (Length(it) = 0);
end;

procedure XMenuRefresh(const Off: string);
var
  sl: TStringList;
begin
  if not XMenuInstalled then
    Exit;
  // tệp Dolphin ghi exe + mức cấu trúc – exe dời chỗ / đổi cấu trúc → ghi lại cả 3 nơi
  sl := TStringList.Create;
  try
    try
      if FileExists(DolphinFile) then
        sl.LoadFromFile(DolphinFile);
    except
      sl.Clear;
    end;
    if (Pos('X-TCK-Sig=' + MenuSig(Off) + LineEnding, sl.Text) = 0) or not DirectoryExists(NautilusDir) then   {noi18n}
      XMenuInstall(Off);
  finally
    sl.Free;
  end;
end;
{$ENDIF}

{$IF NOT DEFINED(WINDOWS) AND NOT DEFINED(LINUX)}
function XMenuInstalled: Boolean;
begin
  Result := False;
end;

function XMenuInstall(const Off: string): Boolean;
begin
  Result := False;
end;

function XMenuRemove: Boolean;
begin
  Result := True;
end;

procedure XMenuRefresh(const Off: string);
begin
end;
{$ENDIF}

end.
