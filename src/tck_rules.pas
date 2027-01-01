{ tCleanKit – bộ quy tắc dọn (data/rules.json, nhúng vào exe thành tài nguyên RULES_JSON – scripts/build-assets.sh).
  Mỗi quy tắc: nhóm, hệ điều hành, tên & giải thích VI/EN, đường dẫn (có biến %TEMP% %LOCALAPPDATA% ~ …, ký tự * trong
  tên thư mục), mẫu tên tệp, tuổi tối thiểu, mức an toàn (0 An toàn · 1 Cân nhắc · 2 Chuyên gia), tiến trình cần đóng,
  kiểu xử lý (files · recyclebin · command · docker · report · ollama-orphans · zalo-cache · zalo-media), cách tự dọn.
  Thứ tự nạp: biến TCK_RULES (tệp thử) › DataDir/rules.json (bản tải về, mới hơn bản nhúng) › bản nhúng.
  Không phụ thuộc LCL. }
unit tck_rules;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TRuleKind = (rkFiles, rkRecycleBin, rkCommand, rkDocker, rkReport, rkOllamaOrphans, rkZaloCache, rkZaloMedia);

  TRule = record
    Id, Group: string;
    OsWin, OsLinux, OsMac: Boolean;
    NameVi, NameEn, DescVi, DescEn, HowVi, HowEn: string;
    Paths: TStringArray;
    Masks: string;          // 'thumbcache_*.db;iconcache_*.db' – '' = mọi tệp
    Recurse: Boolean;
    MinAge: Integer;        // ngày (theo lần sửa cuối)
    Risk: Integer;          // 0 An toàn · 1 Cân nhắc · 2 Chuyên gia
    DefaultOn: Boolean;
    Admin: Boolean;         // cần quyền quản trị / root
    Pro: Boolean;           // gói máy chủ (pfServer)
    Close: TStringArray;    // tiến trình nên đóng trước khi dọn
    Kind: TRuleKind;
    Cmd: string;            // rkCommand: exe|tham số|…
    Needs: string;          // chỉ hiện khi đường dẫn này tồn tại (VD WSUS)
    KillBase: Boolean;      // dọn xong xoá luôn thư mục gốc nếu rỗng (tệp còn sót sau khi gỡ) – quy tắc nội bộ
  end;
  TRuleArray = array of TRule;

  TRuleGroup = record
    Id, NameVi, NameEn, Icon: string;
  end;

const
  { quy tắc nội bộ (không nằm trong rules.json, không hiện ở Chi tiết): tệp còn sót sau khi gỡ phần mềm – mức Cân nhắc }
  LEFTOVER_RULE = 'tck.leftovers';   {noi18n}
  DEVJUNK_RULE = 'tck.devjunk';   {noi18n}

var
  Rules: TRuleArray;
  Groups: array of TRuleGroup;
  RulesVersion: Integer = 0;
  RulesDate: string = '';
  RulesSource: string = '';     // 'embedded' | đường dẫn tệp

{ nạp bộ quy tắc (gọi một lần lúc khởi động; gọi lại sau khi tải bản mới) }
procedure LoadRules;
{ nạp từ chuỗi JSON – False nếu sai định dạng }
{ Apply = False: chỉ kiểm tra hợp lệ (bộ tải về), không thay bộ quy tắc đang dùng }
function LoadRulesJson(const Json: string; out Err: string; Apply: Boolean = True): Boolean;
{ quy tắc chạy được trên hệ điều hành này }
function RuleForThisOs(const R: TRule): Boolean;
function RuleIndex(const Id: string): Integer;
function GroupIndex(const Id: string): Integer;
function RuleName(const R: TRule): string;
function RuleDesc(const R: TRule): string;
function RuleHow(const R: TRule): string;
function GroupName(const Id: string): string;
function GroupIcon(const Id: string): string;
function RiskName(Risk: Integer): string;
function RiskHex(Risk: Integer): string;
function KindName(K: TRuleKind): string;
{ thay biến trong đường dẫn: %TEMP% %LOCALAPPDATA% %APPDATA% %USERPROFILE% %WINDIR% %PROGRAMDATA% %PROGRAMFILES%
  %SYSTEMDRIVE% %OLLAMA_MODELS% %HF_HOME% ~ ; biến rỗng → '' (bỏ đường dẫn). %ALLUSERS% → nhiều đường dẫn. }
function ExpandRulePath(const P: string): TStringArray;
{ mở rộng ký tự * / ? trong tên thư mục: C:\Users\*\AppData → danh sách thư mục có thật }
function ExpandGlobDirs(const P: string): TStringArray;
{ các đường dẫn có thật của quy tắc (đã thay biến, mở rộng *) }
function RulePaths(const R: TRule): TStringArray;
{ chốt chặn sau khi thay biến: đường dẫn THẬT (đã mở rộng) không được là gốc ổ / "\" / tương đối / thư mục người dùng hay thư mục
  cha của nó; Strict (quy tắc không có mẫu tên tệp, thư mục còn sót sau khi gỡ) còn chặn thư mục Windows, Program Files, ProgramData,
  AppData gốc, Tài liệu / Màn hình nền / Tải về / Ảnh…, /usr /etc /var… – VD %TEMP% đặt sai thành "C:\", HOME trống → "~" thành "/" }
function ProtectedPath(const P: string; Strict: Boolean): Boolean;
var
  { thư mục thêm cho loại quy tắc (VD Zalo: vị trí lưu trữ / tệp tải về người dùng đã đổi sang ổ khác) – tck_zalo gán }
  RuleExtraPaths: function(K: TRuleKind): TStringArray = nil;

{ tệp có khớp mẫu (không phân biệt hoa thường trên Windows / macOS) }
function MatchMasks(const FileName, Masks: string): Boolean;
function HomeDir: string;
{ tệp dữ liệu quy tắc nhúng trong exe }
function EmbeddedRulesJson: string;

{ khớp mẫu * và ? (phân biệt hoa thường) }
function WildMatch(const S, P: string): Boolean;

implementation

uses
  StrUtils, Math, fpjson, jsonparser, tck_sys, tck_i18n, tck_assets;

const
  KIND_IDS: array[TRuleKind] of string = ('files', 'recyclebin', 'command', 'docker', 'report', 'ollama-orphans',
    'zalo-cache', 'zalo-media');   {noi18n}

function HomeDir: string;
begin
  {$IFDEF WINDOWS}
  Result := EnvUtf8('USERPROFILE');
  {$ELSE}
  Result := EnvUtf8('HOME');
  {$ENDIF}
  Result := ExcludeTrailingPathDelimiter(Result);
end;

function KindName(K: TRuleKind): string;
begin
  Result := KIND_IDS[K];
end;

function StrArr(D: TJSONData): TStringArray;
var
  i: Integer;
begin
  Result := nil;
  if not (D is TJSONArray) then
    Exit;
  SetLength(Result, TJSONArray(D).Count);
  for i := 0 to TJSONArray(D).Count - 1 do
    Result[i] := TJSONArray(D).Items[i].AsString;
end;

{ chặn bộ quy tắc hỏng / độc hại: đường dẫn trỏ vào (hoặc là thư mục cha của) gốc ổ, thư mục người dùng, Tài liệu, Màn hình nền,
  Tải về, Ảnh, Video, Nhạc, OneDrive, Windows, Program Files… mà không có mẫu tên tệp giới hạn (mẫu * / *.* coi như không có);
  có ".." hoặc ký tự đại diện ở 2 cấp đầu → từ chối cả bộ (dữ liệu người dùng không bao giờ là "rác") }
function UnsafeRulePath(const P, Mask: string): Boolean;
const
  BAD: array[0..27] of string = ('~', '%userprofile%', '%homepath%', '%homedrive%', '%systemdrive%', '%windir%', '%systemroot%',
    '%programfiles%', '%programfiles(x86)%', '%programw6432%', '%programdata%', '%appdata%', '%localappdata%', '%public%', '%allusers%',
    '%onedrive%', '%onedrivecommercial%', '%onedriveconsumer%', '%userprofile%\documents', '%userprofile%\desktop',
    '%userprofile%\pictures', '%userprofile%\videos', '%userprofile%\music', '%userprofile%\downloads', '%userprofile%\onedrive',
    '~\documents', '~\desktop', '~\downloads');   {noi18n}
  BAD2: array[0..15] of string = ('~\pictures', '~\videos', '~\music', '~\library', '~\onedrive', '\home', '\users', '\etc',
    '\usr', '\var', '\opt', '\applications', '\system', '\library', 'c:\users', 'c:\windows');   {noi18n}
var
  q, b, m: string;
  segs: TStringArray;
  k: Integer;
begin
  q := LowerCase(Trim(P));
  q := StringReplace(q, '/', '\', [rfReplaceAll]);
  while Pos('\\', q) > 0 do
    q := StringReplace(q, '\\', '\', [rfReplaceAll]);
  while (Length(q) > 1) and (q[Length(q)] = '\') do
    Delete(q, Length(q), 1);
  if (q = '') or (q = '\') or (Pos('..', q) > 0) then
    Exit(True);
  // gốc ổ: C: · C:\
  if (Length(q) = 2) and (q[1] in ['a'..'z']) and (q[2] = ':') then
    Exit(True);
  // ký tự đại diện ở 2 cấp đầu (C:\* · %USERPROFILE%\* · ~/*)
  segs := q.Split(['\']);
  for k := 0 to Min(1, High(segs)) do
    if (Pos('*', segs[k]) > 0) or (Pos('?', segs[k]) > 0) then
      Exit(True);
  m := Trim(Mask);
  if (m = '*') or (m = '*.*') then
    m := '';
  if m <> '' then
    Exit(False);   // có mẫu tên tệp giới hạn (VD *.crdownload) – chỉ khớp loại tệp đó
  // trùng hoặc là thư mục cha của chỗ cần bảo vệ
  for b in BAD do
    if (q = b) or AnsiStartsStr(q + '\', b + '\') then
      Exit(True);
  for b in BAD2 do
    if (q = b) or AnsiStartsStr(q + '\', b + '\') then
      Exit(True);
  Result := False;
end;

function SameCmdAsCurrent(const Id, Cmd: string): Boolean;
var
  k: Integer;
begin
  for k := 0 to High(Rules) do
    if Rules[k].Id = Id then
      Exit(Rules[k].Cmd = Cmd);
  Result := False;
end;

function LoadRulesJson(const Json: string; out Err: string; Apply: Boolean): Boolean;
var
  j: TJSONData;
  o, ro: TJSONObject;
  a: TJSONArray;
  i, k: Integer;
  r: TRule;
  os, kn: string;
  nr: TRuleArray;
begin
  Result := False;
  Err := '';
  try
    j := GetJSON(Json);
  except
    on E: Exception do
    begin
      Err := E.Message;
      Exit;
    end;
  end;
  try
    if not (j is TJSONObject) then
    begin
      Err := 'not an object';   {noi18n}
      Exit;
    end;
    o := TJSONObject(j);
    if not (o.Find('rules') is TJSONArray) then
    begin
      Err := 'no rules';   {noi18n}
      Exit;
    end;
    a := TJSONArray(o.Find('rules'));
    nr := nil;
    SetLength(nr, a.Count);
    for i := 0 to a.Count - 1 do
    begin
      ro := a.Objects[i];
      r := Default(TRule);
      r.Id := ro.Get('id', '');
      r.Group := ro.Get('group', 'system');
      if ro.Find('os') is TJSONArray then
        for os in StrArr(ro.Find('os')) do
          if os = 'win' then r.OsWin := True
          else if os = 'linux' then r.OsLinux := True
          else if os = 'mac' then r.OsMac := True;
      r.NameVi := ro.Get('vi', r.Id);
      r.NameEn := ro.Get('en', r.NameVi);
      r.DescVi := ro.Get('dvi', '');
      r.DescEn := ro.Get('den', r.DescVi);
      r.HowVi := ro.Get('how_vi', '');
      r.HowEn := ro.Get('how_en', r.HowVi);
      r.Paths := StrArr(ro.Find('paths'));
      r.Masks := ro.Get('mask', '');
      for os in r.Paths do
        if UnsafeRulePath(os, r.Masks) then
        begin
          Err := Format('unsafe path in rule %s: %s', [r.Id, os]);   {noi18n}
          Exit;
        end;
      r.Recurse := ro.Get('recurse', True);
      r.MinAge := ro.Get('minAge', 0);
      r.Risk := ro.Get('risk', 0);
      r.DefaultOn := ro.Get('on', r.Risk = 0);
      r.Admin := ro.Get('admin', False);
      r.Pro := ro.Get('pro', False);
      r.Close := StrArr(ro.Find('close'));
      r.Cmd := ro.Get('cmd', '');
      // bộ tải về (Apply = False) không được thêm / đổi lệnh chạy: lệnh phải trùng đúng quy tắc cùng mã trong bộ đang dùng
      if (not Apply) and (r.Cmd <> '') and not SameCmdAsCurrent(r.Id, r.Cmd) then
      begin
        Err := Format('command not allowed in downloaded rule %s', [r.Id]);   {noi18n}
        Exit;
      end;
      r.Needs := ro.Get('needs', '');
      kn := ro.Get('kind', 'files');
      r.Kind := rkFiles;
      for k := 0 to Ord(High(TRuleKind)) do
        if KIND_IDS[TRuleKind(k)] = kn then
          r.Kind := TRuleKind(k);
      nr[i] := r;
    end;
    // quy tắc nội bộ: không thuộc hệ điều hành nào → ApplicableIdx bỏ qua; tck_clean dùng theo chỉ số
    SetLength(nr, Length(nr) + 1);
    r := Default(TRule);
    r.Id := LEFTOVER_RULE;
    r.Group := 'internal';   {noi18n}
    r.NameVi := 'Tệp còn sót sau khi gỡ phần mềm';   {noi18n}
    r.NameEn := 'Leftovers after uninstall';   {noi18n}
    r.DescVi := 'Thư mục / tệp của phần mềm đã gỡ, do người dùng chọn ở Phần mềm › Đã cài đặt.';   {noi18n}
    r.DescEn := 'Folders / files of an uninstalled program, picked by the user in Software › Installed.';   {noi18n}
    r.Recurse := True;
    r.Risk := 1;
    r.Kind := rkFiles;
    r.KillBase := True;
    nr[High(nr)] := r;
    SetLength(nr, Length(nr) + 1);
    r := Default(TRule);
    r.Id := DEVJUNK_RULE;
    r.Group := 'internal';   {noi18n}
    r.NameVi := 'Thư mục dựng lại được của dự án';   {noi18n}
    r.NameEn := 'Rebuildable project folders';   {noi18n}
    r.DescVi := 'node_modules, .venv, target, build… của dự án lập trình, do người dùng chọn ở AI & Lập trình › Dự án ít dùng.';   {noi18n}
    r.DescEn := 'node_modules, .venv, target, build… of coding projects, picked by the user in AI & Developer › Unused projects.';   {noi18n}
    r.Recurse := True;
    r.Risk := 1;
    r.Kind := rkFiles;
    r.KillBase := True;
    nr[High(nr)] := r;
    SetLength(nr, Length(nr) + 1);
    r := Default(TRule);
    r.Id := 'tck.usbjunk';   {noi18n}  // USBJUNK_RULE (tck_usbjunk)
    r.Group := 'system';   {noi18n}
    r.NameVi := 'Tệp rác hệ điều hành trên USB / thẻ nhớ';   {noi18n}
    r.NameEn := 'OS junk files on USB drives / memory cards';   {noi18n}
    r.DescVi := '.DS_Store, ._*, Thumbs.db, .Trashes, .Spotlight-V100… do macOS / Windows tự tạo trên ổ rời.';   {noi18n}
    r.DescEn := '.DS_Store, ._*, Thumbs.db, .Trashes, .Spotlight-V100… created by macOS / Windows on removable drives.';   {noi18n}
    r.HowVi := 'Hệ điều hành tự tạo lại khi cần; không ảnh hưởng ảnh, tài liệu trên ổ.';   {noi18n}
    r.HowEn := 'The OS recreates them when needed; photos and documents on the drive are not affected.';   {noi18n}
    r.Recurse := True;
    r.Risk := 0;
    r.Kind := rkFiles;
    nr[High(nr)] := r;
    SetLength(nr, Length(nr) + 1);
    r := Default(TRule);
    r.Id := 'tck.extjunk';   {noi18n}  // EXTJUNK_RULE (tck_browserext)
    r.Group := 'browser';   {noi18n}
    r.NameVi := 'Dữ liệu còn sót của extension trình duyệt';   {noi18n}
    r.NameEn := 'Leftover browser extension data';   {noi18n}
    r.DescVi := 'Dữ liệu của extension đã gỡ và phiên bản cũ của extension, do người dùng chọn. Không gỡ extension đang cài.';   {noi18n}
    r.DescEn := 'Data of removed extensions and old extension versions, picked by the user. Installed extensions are not removed.';   {noi18n}
    r.HowVi := 'Đóng trình duyệt trước khi dọn. Gỡ extension thì làm trong trang quản lý extension của trình duyệt.';   {noi18n}
    r.HowEn := 'Close the browser first. To remove an extension, use the browser''s extensions page.';   {noi18n}
    r.Recurse := True;
    r.Risk := 1;
    r.Kind := rkFiles;
    r.KillBase := True;
    nr[High(nr)] := r;
    if not Apply then
      Exit(True);
    Rules := nr;
    Groups := nil;
    if o.Find('groups') is TJSONArray then
    begin
      a := TJSONArray(o.Find('groups'));
      SetLength(Groups, a.Count);
      for i := 0 to a.Count - 1 do
      begin
        Groups[i].Id := a.Objects[i].Get('id', '');
        Groups[i].NameVi := a.Objects[i].Get('vi', Groups[i].Id);
        Groups[i].NameEn := a.Objects[i].Get('en', Groups[i].NameVi);
        Groups[i].Icon := a.Objects[i].Get('icon', 'box');
      end;
    end;
    RulesVersion := o.Get('version', 0);
    RulesDate := o.Get('date', '');
    Result := Length(Rules) > 0;
  finally
    j.Free;
  end;
end;

function EmbeddedRulesJson: string;
var
  rs: TStream;
  ss: TStringStream;
begin
  Result := '';
  rs := ResStream('RULES_JSON');
  if rs = nil then
    Exit;
  ss := TStringStream.Create('');
  try
    ss.CopyFrom(rs, 0);
    Result := ss.DataString;
  finally
    ss.Free;
    rs.Free;
  end;
end;

function ReadText(const FN: string): string;
var
  ss: TStringStream;
begin
  Result := '';
  ss := TStringStream.Create('');
  try
    try
      ss.LoadFromFile(FN);
      Result := ss.DataString;
    except
      Result := '';
    end;
  finally
    ss.Free;
  end;
end;

function DateOf(const Json: string): string;
var
  j: TJSONData;
begin
  Result := '';
  try
    j := GetJSON(Json);
    try
      if j is TJSONObject then
        Result := TJSONObject(j).Get('date', '');
    finally
      j.Free;
    end;
  except
    Result := '';
  end;
end;

procedure LoadRules;
var
  fn, emb, dl, err: string;
begin
  fn := EnvUtf8('TCK_RULES');
  if (fn <> '') and FileExists(fn) and LoadRulesJson(ReadText(fn), err) then
  begin
    RulesSource := fn;
    Exit;
  end;
  emb := EmbeddedRulesJson;
  fn := DataDir + 'rules.json';
  // bản tải về chỉ dùng khi mới hơn bản nhúng (ngày phát hành bộ quy tắc)
  if FileExists(fn) then
  begin
    dl := ReadText(fn);
    if (DateOf(dl) > DateOf(emb)) and LoadRulesJson(dl, err) then
    begin
      RulesSource := fn;
      Exit;
    end;
  end;
  if (emb <> '') and LoadRulesJson(emb, err) then
    RulesSource := 'embedded'   {noi18n}
  else
  begin
    // chạy từ mã nguồn khi chưa dựng tài nguyên: data/rules.json cạnh exe / thư mục cha
    fn := ExeDir + 'data' + PathDelim + 'rules.json';
    if not FileExists(fn) then
      fn := ExeDir + '..' + PathDelim + 'data' + PathDelim + 'rules.json';
    if FileExists(fn) and LoadRulesJson(ReadText(fn), err) then
      RulesSource := fn;
  end;
end;

function RuleForThisOs(const R: TRule): Boolean;
begin
  {$IFDEF WINDOWS}
  Result := R.OsWin;
  {$ELSE}
  {$IFDEF DARWIN}
  Result := R.OsMac;
  {$ELSE}
  Result := R.OsLinux;
  {$ENDIF}
  {$ENDIF}
  if Result and (R.Needs <> '') then
    Result := Length(ExpandRulePath(R.Needs)) > 0;
end;

function RuleIndex(const Id: string): Integer;
var
  i: Integer;
begin
  for i := 0 to High(Rules) do
    if Rules[i].Id = Id then
      Exit(i);
  Result := -1;
end;

function GroupIndex(const Id: string): Integer;
var
  i: Integer;
begin
  for i := 0 to High(Groups) do
    if Groups[i].Id = Id then
      Exit(i);
  Result := -1;
end;

function RuleName(const R: TRule): string;
begin
  Result := IfThen(IsVi, R.NameVi, R.NameEn);
end;

function RuleDesc(const R: TRule): string;
begin
  Result := IfThen(IsVi, R.DescVi, R.DescEn);
end;

function RuleHow(const R: TRule): string;
begin
  Result := IfThen(IsVi, R.HowVi, R.HowEn);
end;

function GroupName(const Id: string): string;
var
  i: Integer;
begin
  i := GroupIndex(Id);
  if i < 0 then
    Exit(Id);
  Result := IfThen(IsVi, Groups[i].NameVi, Groups[i].NameEn);
end;

function GroupIcon(const Id: string): string;
var
  i: Integer;
begin
  i := GroupIndex(Id);
  if i < 0 then
    Exit('box');   {noi18n}
  Result := Groups[i].Icon;
end;

function RiskName(Risk: Integer): string;
begin
  case Risk of
    0: Result := _('An toàn');
    1: Result := _('Cân nhắc');
  else
    Result := _('Chuyên gia');
  end;
end;

function RiskHex(Risk: Integer): string;
begin
  case Risk of
    0: Result := '#15803D';
    1: Result := '#D97706';
  else
    Result := '#DC2626';
  end;
end;

{ ---------- đường dẫn ---------- }

function EnvPath(const Name: string): string;
var
  u: string;
begin
  u := UpperCase(Name);
  Result := '';
  {$IFDEF WINDOWS}
  if u = 'TEMP' then
  begin
    Result := EnvUtf8('TEMP');
    if Result = '' then
      Result := EnvUtf8('TMP');
  end
  else if u = 'WINDIR' then
  begin
    Result := EnvUtf8('WINDIR');
    if Result = '' then
      Result := EnvUtf8('SystemRoot');
  end
  else if u = 'PROGRAMFILES' then
    Result := EnvUtf8('ProgramW6432');
  if Result = '' then
    Result := EnvUtf8(Name);
  if (Result = '') and (u = 'HF_HOME') then
    Result := HomeDir + '\.cache\huggingface';
  {$ELSE}
  if u = 'TEMP' then
    Result := GetTempDir(False)
  else if u = 'HF_HOME' then
  begin
    Result := EnvUtf8('HF_HOME');
    if Result = '' then
      Result := HomeDir + '/.cache/huggingface';
  end
  else
    Result := EnvUtf8(Name);
  {$ENDIF}
  Result := ExcludeTrailingPathDelimiter(Result);
end;

function UserProfiles: TStringArray;
var
  base: string;
  sr: TSearchRec;
  lo: string;
begin
  Result := nil;
  {$IFDEF WINDOWS}
  base := EnvUtf8('SystemDrive') + '\Users\';
  {$ELSE}
  {$IFDEF DARWIN}
  base := '/Users/';
  {$ELSE}
  base := '/home/';
  {$ENDIF}
  {$ENDIF}
  if FindFirst(base + '*', faDirectory, sr) = 0 then
  begin
    repeat
      lo := LowerCase(sr.Name);
      if (sr.Attr and faDirectory <> 0) and (sr.Attr and faSymLink = 0) and (lo <> '.') and (lo <> '..') and
        (lo <> 'public') and (lo <> 'default') and (lo <> 'default user') and (lo <> 'all users') and
        (lo <> 'shared') and (Pos('defaultapppool', lo) = 0) then
      begin
        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := base + sr.Name;
      end;
    until FindNext(sr) <> 0;
    SysUtils.FindClose(sr);
  end;
end;

function ExpandRulePath(const P: string): TStringArray;
var
  s, v, val: string;
  i, j: Integer;
  profs: TStringArray;
begin
  Result := nil;
  s := P;
  {$IFNDEF WINDOWS}
  s := StringReplace(s, '\', '/', [rfReplaceAll]);
  {$ELSE}
  s := StringReplace(s, '/', '\', [rfReplaceAll]);
  {$ENDIF}
  if (s <> '') and (s[1] = '~') then
  begin
    if HomeDir = '' then
      Exit(nil);   // HOME / USERPROFILE trống: "~/.cache" không được thành "/.cache"
    s := HomeDir + Copy(s, 2, MaxInt);
  end;
  // %ALLUSERS% → mỗi hồ sơ một đường dẫn
  if Pos('%ALLUSERS%', UpperCase(s)) > 0 then
  begin
    profs := UserProfiles;
    for i := 0 to High(profs) do
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := StringReplace(s, '%ALLUSERS%', profs[i], [rfIgnoreCase]);
    end;
    Exit;
  end;
  // các biến %…%
  i := Pos('%', s);
  while i > 0 do
  begin
    j := PosEx('%', s, i + 1);
    if j = 0 then
      Break;
    v := Copy(s, i + 1, j - i - 1);
    val := EnvPath(v);
    if val = '' then
      Exit(nil);   // biến không có trên máy này → bỏ đường dẫn
    s := Copy(s, 1, i - 1) + val + Copy(s, j + 1, MaxInt);
    i := Pos('%', s);
  end;
  SetLength(Result, 1);
  Result[0] := s;
end;

function HasWild(const S: string): Boolean;
begin
  Result := (Pos('*', S) > 0) or (Pos('?', S) > 0);
end;

function ExpandGlobDirs(const P: string): TStringArray;
var
  parts: TStringArray;
  cur, next: TStringArray;
  i, k: Integer;
  sr: TSearchRec;
  pre, seg: string;
begin
  Result := nil;
  if not HasWild(P) then
  begin
    if DirectoryExists(P) or FileExists(P) then
    begin
      SetLength(Result, 1);
      Result[0] := ExcludeTrailingPathDelimiter(P);
    end;
    Exit;
  end;
  parts := P.Split([PathDelim]);
  SetLength(cur, 1);
  cur[0] := '';
  for i := 0 to High(parts) do
  begin
    seg := parts[i];
    next := nil;
    for k := 0 to High(cur) do
    begin
      if i = 0 then
        pre := ''
      else
        pre := cur[k] + PathDelim;
      if not HasWild(seg) then
      begin
        SetLength(next, Length(next) + 1);
        next[High(next)] := pre + seg;
      end
      else if FindFirst(pre + seg, faAnyFile, sr) = 0 then
      begin
        repeat
          if (sr.Name <> '.') and (sr.Name <> '..') and (sr.Attr and faSymLink = 0) and
            ((sr.Attr and faDirectory <> 0) or (i = High(parts))) then
          begin
            SetLength(next, Length(next) + 1);
            next[High(next)] := pre + sr.Name;
          end;
        until FindNext(sr) <> 0;
        SysUtils.FindClose(sr);
      end;
    end;
    cur := next;
    if Length(cur) = 0 then
      Exit;
  end;
  for k := 0 to High(cur) do
    if DirectoryExists(cur[k]) or FileExists(cur[k]) then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := cur[k];
    end;
end;

{ chuẩn hoá để so sánh chốt chặn: bỏ khoảng trắng, dấu phân cách thừa ở cuối, chữ thường (Windows / macOS) }
function NormProt(const P: string): string;
begin
  Result := Trim(P);
  {$IFDEF WINDOWS}
  Result := StringReplace(Result, '/', '\', [rfReplaceAll]);
  {$ENDIF}
  {$IF defined(WINDOWS) or defined(DARWIN)}
  Result := LowerCase(Result);
  {$ENDIF}
  while (Length(Result) > 1) and (Result[Length(Result)] = PathDelim) do
    Delete(Result, Length(Result), 1);
end;

function ProtectedPath(const P: string; Strict: Boolean): Boolean;
var
  q, h, x, rest: string;
  prot: TStringList;
  k: Integer;

  procedure Add(const D: string);
  begin
    if Trim(D) <> '' then
      prot.Add(NormProt(D));
  end;

begin
  q := NormProt(P);
  if q = '' then
    Exit(True);
  if Pos(PathDelim + '..' + PathDelim, PathDelim + q + PathDelim) > 0 then
    Exit(True);
  {$IFDEF WINDOWS}
  // \\?\C:\… · \\?\UNC\máy\chia-sẻ\… → dạng thường
  if Copy(q, 1, 8) = '\\?\unc\' then
    q := '\\' + Copy(q, 9, MaxInt)
  else if Copy(q, 1, 4) = '\\?\' then
    q := Copy(q, 5, MaxInt);
  if Copy(q, 1, 2) = '\\' then
  begin
    // UNC: phải sâu hơn \\máy\chia-sẻ
    rest := Copy(q, 3, MaxInt);
    k := Pos('\', rest);
    if (k = 0) or (PosEx('\', rest, k + 1) = 0) then
      Exit(True);
  end
  else if not ((Length(q) >= 3) and (q[1] in ['a'..'z']) and (q[2] = ':') and (q[3] = '\')) then
    Exit(True)   // tương đối / "\" / "C:" – không biết trỏ vào đâu
  else if Length(q) <= 3 then
    Exit(True);  // gốc ổ C:\
  {$ELSE}
  if (q[1] <> '/') or (q = '/') then
    Exit(True);
  {$ENDIF}
  prot := TStringList.Create;
  try
    h := HomeDir;
    if h = '' then
      Exit(True);   // không biết thư mục người dùng → không dọn gì
    Add(h);
    if Strict then
    begin
      {$IFDEF WINDOWS}
      for x in ['WINDIR', 'SystemRoot', 'ProgramFiles', 'ProgramFiles(x86)', 'ProgramW6432', 'ProgramData', 'APPDATA',
        'LOCALAPPDATA', 'PUBLIC', 'OneDrive', 'OneDriveConsumer', 'OneDriveCommercial'] do   {noi18n}
        Add(EnvUtf8(x));
      if EnvUtf8('SystemDrive') <> '' then
        Add(EnvUtf8('SystemDrive') + '\Users');   {noi18n}
      for x in ['Documents', 'Desktop', 'Downloads', 'Pictures', 'Videos', 'Music', 'OneDrive', 'Favorites', 'Contacts',
        'Saved Games', 'AppData', 'AppData\Local', 'AppData\Roaming', 'AppData\LocalLow'] do   {noi18n}
        Add(h + '\' + x);
      {$ELSE}
      for x in ['/home', '/root', '/usr', '/etc', '/var', '/opt', '/boot', '/bin', '/sbin', '/lib', '/lib64', '/srv',
        '/mnt', '/media', '/Applications', '/System', '/Library', '/Users', '/Volumes', '/private'] do   {noi18n}
        Add(x);
      for x in ['Documents', 'Desktop', 'Downloads', 'Pictures', 'Videos', 'Movies', 'Music', 'Public', 'Templates',
        'Library', '.config', '.local', '.local/share', '.ssh', '.gnupg'] do   {noi18n}
        Add(h + '/' + x);
      {$ENDIF}
    end;
    // trùng hoặc là thư mục cha của chỗ cần bảo vệ
    for k := 0 to prot.Count - 1 do
      if (q = prot[k]) or AnsiStartsStr(q + PathDelim, prot[k] + PathDelim) then
        Exit(True);
  finally
    prot.Free;
  end;
  Result := False;
end;

function RulePaths(const R: TRule): TStringArray;
var
  i, j, k, n: Integer;
  ex, gl: TStringArray;
  dup, strict: Boolean;
begin
  Result := nil;
  strict := (Trim(R.Masks) = '') or (Trim(R.Masks) = '*') or (Trim(R.Masks) = '*.*');
  for i := 0 to High(R.Paths) do
  begin
    ex := ExpandRulePath(R.Paths[i]);
    for j := 0 to High(ex) do
    begin
      gl := ExpandGlobDirs(ex[j]);
      for k := 0 to High(gl) do
      begin
        dup := ProtectedPath(gl[k], strict);   // đường dẫn thật trỏ vào chỗ không được dọn → bỏ
        for n := 0 to High(Result) do
          if SameFileName(Result[n], gl[k]) then
            dup := True;
        if not dup then
        begin
          SetLength(Result, Length(Result) + 1);
          Result[High(Result)] := gl[k];
        end;
      end;
    end;
  end;
  if Assigned(RuleExtraPaths) then
  begin
    gl := RuleExtraPaths(R.Kind);
    for k := 0 to High(gl) do
    begin
      dup := ProtectedPath(gl[k], strict);
      for n := 0 to High(Result) do
        if SameFileName(Result[n], gl[k]) then
          dup := True;
      if not dup and DirectoryExists(gl[k]) then
      begin
        SetLength(Result, Length(Result) + 1);
        Result[High(Result)] := gl[k];
      end;
    end;
  end;
end;

{ khớp mẫu * và ? (không dùng unit Masks của LazUtils để bản dòng lệnh dựng bằng fpc thuần) }
function WildMatch(const S, P: string): Boolean;
var
  i, j, star, mark: Integer;
begin
  i := 1;
  j := 1;
  star := 0;
  mark := 0;
  while i <= Length(S) do
  begin
    if (j <= Length(P)) and ((P[j] = '?') or (P[j] = S[i])) then
    begin
      Inc(i);
      Inc(j);
    end
    else if (j <= Length(P)) and (P[j] = '*') then
    begin
      star := j;
      mark := i;
      Inc(j);
    end
    else if star > 0 then
    begin
      j := star + 1;
      Inc(mark);
      i := mark;
    end
    else
      Exit(False);
  end;
  while (j <= Length(P)) and (P[j] = '*') do
    Inc(j);
  Result := j > Length(P);
end;

function MatchMasks(const FileName, Masks: string): Boolean;
var
  m: string;
begin
  if (Masks = '') or (Masks = '*') then
    Exit(True);
  for m in Masks.Split([';']) do
    if m <> '' then
    begin
      {$IF defined(WINDOWS) or defined(DARWIN)}
      if WildMatch(LowerCase(FileName), LowerCase(m)) then
        Exit(True);
      {$ELSE}
      if WildMatch(FileName, m) then
        Exit(True);
      {$ENDIF}
    end;
  Result := False;
end;

end.
