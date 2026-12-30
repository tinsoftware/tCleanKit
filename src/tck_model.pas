{ tCleanKit – dữ liệu của app (portable – tck_sys.DataDir): cài đặt, lịch sử các lần dọn (runs.json), nhãn tài khoản
  Zalo người dùng tự đặt. Không phụ thuộc LCL. Tệp: settings.json · runs.json · clean-log/*.csv · quarantine/*.tsv }
unit tck_model;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, SyncObjs, fpjson;

const
  { cách dọn (Settings.CleanMode) }
  CM_BY_RISK = 0;     // theo mức an toàn: An toàn xoá hẳn · Cân nhắc / Chuyên gia vào cách ly (khuyên dùng)
  CM_QUARANTINE = 1;  // mọi mục vào cách ly
  CM_RECYCLE = 2;     // vào Thùng rác của hệ điều hành
  CM_DELETE = 3;      // xoá hẳn

  { lịch dọn tự động }
  SK_DAILY = 0;
  SK_WEEKLY = 1;
  SK_MONTHLY = 2;

type
  TSettings = class
  public
    Lang: string;
    Zoom: Integer;
    ShowPromo: Boolean;
    Anim: Boolean;              // hiệu ứng thẻ Dọn dẹp (tắt cho máy yếu / người cần giảm chuyển động)
    AutoUpdate, AutoInstall: Boolean;
    LastUpdCheck: Double;
    SkipVersion, Proxy: string;
    UpdLatest, UpdPub: string;  // bản mới nhất & ngày phát hành của lần kiểm tra gần nhất – màu nút phiên bản lúc mở app
    RulesAutoUpdate: Boolean;   // tải bộ quy tắc mới từ Release chính thức (RulesUrl)
    LastRulesCheck: Double;     // lần tự tải bộ quy tắc gần nhất (mỗi 7 ngày)
    XMenuOff: string;           // menu chuột phải: mã các lệnh tắt, cách nhau dấu phẩy
    SafeKeepDay: Boolean;       // mục An toàn cũng vào cách ly, tự xả sau 1 ngày (lấy lại được trong ngày)
    CleanMode: Integer;
    QuarantineDays: Integer;
    Excludes: TStringList;      // loại trừ – dữ liệu cá nhân (xanh lá)
    Selected: TStringList;      // id quy tắc người dùng chọn (trống = mặc định của bộ quy tắc)
    Unselected: TStringList;    // id quy tắc mặc định bật mà người dùng bỏ chọn
    AiDirs: TStringList;        // thư mục model AI tự thêm (ComfyUI, Stable Diffusion…)
    ZaloNames: TStringList;     // mã tài khoản Zalo=tên gợi nhớ (dữ liệu cá nhân)
    ZaloDirs: TStringList;      // thư mục Zalo tự thêm (vị trí lưu trữ / tệp tải về ở ổ khác – dữ liệu cá nhân)
    { lịch dọn tự động (Pro) }
    SchedOn: Boolean;
    SchedKind, SchedDay, SchedHour: Integer;
    SchedIdle, SchedAc: Boolean;
    SchedFreePct: Integer;      // chỉ dọn khi ổ hệ thống còn trống dưới N% (0 = luôn dọn)
    { trợ lý AI (MCP) }
    McpWrite: Boolean;          // cho phép công cụ dọn / hoàn tác (2 bước, mã xác nhận) – Pro
    { báo cáo dọn (Lịch sử › Xuất báo cáo) }
    ReportClean: Boolean;       // báo cáo sạch – Pro (chỉ áp dụng khi ProAllowed, lúc ghi tệp)
    ReportOrg: string;          // tên đơn vị in trên báo cáo (dữ liệu cá nhân)
    LastScanBytes: Int64;
    LastScanAt: Double;
    constructor Create;
    destructor Destroy; override;
  end;

  TRunInfo = record
    Id: string;          // 20261215-143005
    At: TDateTime;
    Source: string;      // gui · cli · auto · mcp
    Rules: string;       // id, cách nhau dấu phẩy
    Files: Int64;
    Bytes: Int64;        // tổng đã dọn
    Freed: Int64;        // đã giải phóng ngay (xoá hẳn / lệnh)
    Quarantined: Int64;  // đang cách ly (giải phóng khi hết hạn hoặc xả cách ly)
    Failed: Integer;     // tệp không xoá được (đang dùng, không có quyền)
    Undone: Boolean;
    Purged: Boolean;     // đã xả cách ly
    Log: string;         // đường dẫn nhật ký CSV
  end;
  TRunArray = array of TRunInfo;

  TStore = class
  private
    FCs: SyncObjs.TCriticalSection;
    FDepth: Integer;      // Lock lồng nhau trong cùng tiến trình – khoá tệp chỉ lấy ở lần ngoài cùng
    FFileLock: PtrInt;
    FRunsBad: Boolean;    // runs.json có mà đọc hỏng → SaveRuns giữ bản cũ (.bad-…) trước khi ghi
    // giá trị riêng của người dùng trước khi chính sách tổ chức đè lên – Save ghi lại các giá trị này, không ghi của chính sách
    FUserMode, FUserDays: Integer;
    FUserExcl: string;
  public
    Settings: TSettings;
    Runs: TRunArray;
    function UserExcludes(L: TStrings): TStrings;
    constructor Create;
    destructor Destroy; override;
    procedure Load;
    procedure Save;
    procedure LoadRuns;
    procedure SaveRuns;
    procedure AddRun(const R: TRunInfo);
    { đọc / ghi thẳng tệp runs.json (không qua Store.Runs) – dùng ở luồng nền }
    function ReadRunsFile: TRunArray;
    procedure WriteRunsFile(const R: TRunArray);
    { sửa một bản ghi trong tệp: cộng phần đang cách ly / đã giải phóng, đánh dấu hoàn tác / đã xả }
    function PatchRun(const Id: string; QuarDelta, FreedDelta: Int64; SetUndone, SetPurged: Boolean): Boolean;
    function HasRunInFile(const Id: string): Boolean;
    function RunIndex(const Id: string): Integer;
    procedure Lock;
    procedure Unlock;
    { quy tắc có được chọn không (theo lựa chọn người dùng, mặc định của bộ quy tắc) }
    function RuleSelected(const Id: string; DefaultOn: Boolean): Boolean;
    procedure SetRuleSelected(const Id: string; On, DefaultOn: Boolean);
    function ZaloName(const AccId: string): string;
  end;

var
  Store: TStore = nil;

function NewRunId: string;
{ nhật ký thao tác quan trọng (kích hoạt / gỡ bản quyền, đặt lịch, chuyển Zalo, gộp model) – DataDir/audit.log }
procedure AuditLog(const Action, Detail: string);
function AuditFile: string;
function TotalFreed: Int64;

{ khoá giữa các tiến trình: tệp DataDir/<Name>.lock (chờ tối đa 10 giây; -1 = không lấy được – vẫn làm tiếp) }
function DataFileLock(const Name: string): PtrInt;
procedure DataFileUnlock(H: PtrInt);

function RunIndexIn(const A: TRunArray; const Id: string): Integer;

implementation

uses
  jsonparser, DateUtils, Math, tck_sys, tck_policy;

constructor TSettings.Create;
begin
  Lang := 'auto';
  Zoom := 110;
  ShowPromo := True;
  Anim := True;
  AutoUpdate := True;
  AutoInstall := True;
  RulesAutoUpdate := True;
  CleanMode := CM_BY_RISK;
  QuarantineDays := 7;
  Excludes := TStringList.Create;
  Selected := TStringList.Create;
  Unselected := TStringList.Create;
  AiDirs := TStringList.Create;
  ZaloDirs := TStringList.Create;
  ZaloNames := TStringList.Create;
  SchedKind := SK_WEEKLY;
  SchedDay := 1;
  SchedHour := 12;
  SchedIdle := True;
  SchedAc := True;
  SchedFreePct := 0;
  McpWrite := True;
end;

destructor TSettings.Destroy;
begin
  Excludes.Free;
  Selected.Free;
  Unselected.Free;
  AiDirs.Free;
  ZaloDirs.Free;
  ZaloNames.Free;
  inherited Destroy;
end;

constructor TStore.Create;
begin
  FCs := SyncObjs.TCriticalSection.Create;
  FFileLock := -1;
  Settings := TSettings.Create;
end;

destructor TStore.Destroy;
begin
  Settings.Free;
  FCs.Free;
  inherited Destroy;
end;

{ khoá giữa các tiến trình (giao diện · tCleanKit-cli --auto theo lịch · MCP · extension cùng ghi DataDir):
  tệp DataDir/<Name>.lock mở độc quyền; chờ tối đa 10 giây rồi làm tiếp (không treo vì tiến trình khác chết giữa chừng –
  hệ điều hành tự nhả khoá khi tiến trình thoát) }
function DataFileLock(const Name: string): PtrInt;
var
  fn: string;
  t: Integer;
  h: THandle;
begin
  Result := -1;
  fn := DataDir + Name + '.lock';
  ForceDirectories(DataDir);
  if not FileExists(fn) then
  begin
    h := FileCreate(fn);
    if h = THandle(-1) then
      Exit;   // thư mục dữ liệu chỉ đọc: không có gì để khoá – không chờ 10 giây mỗi lần
    FileClose(h);
  end;
  // fmShareExclusive: Windows mở độc quyền, Unix flock(LOCK_EX | LOCK_NB) – tiến trình khác chờ; hệ điều hành tự nhả khi thoát
  for t := 1 to 200 do
  begin
    h := FileOpen(fn, fmOpenReadWrite or fmShareExclusive);
    if h <> THandle(-1) then
      Exit(PtrInt(h));
    Sleep(50);
  end;
end;

procedure DataFileUnlock(H: PtrInt);
begin
  if H >= 0 then
    FileClose(THandle(H));
end;

procedure TStore.Lock;
begin
  FCs.Enter;
  Inc(FDepth);
  if FDepth = 1 then
    FFileLock := DataFileLock('store');   {noi18n}
end;

procedure TStore.Unlock;
begin
  if FDepth = 1 then
  begin
    DataFileUnlock(FFileLock);
    FFileLock := -1;
  end;
  Dec(FDepth);
  FCs.Leave;
end;

function ReadJson(const FN: string): TJSONData;
var
  ss: TStringStream;
begin
  Result := nil;
  // bản cũ (trước khi ghi nguyên tử) có thể bị tắt giữa lúc xoá và đổi tên – chỉ còn .tmp
  if not FileExists(FN) and FileExists(FN + '.tmp') then
    Exit(ReadJson(FN + '.tmp'));
  if not FileExists(FN) then
    Exit;
  ss := TStringStream.Create('');
  try
    try
      ss.LoadFromFile(FN);
      Result := GetJSON(ss.DataString);
    except
      Result := nil;
    end;
  finally
    ss.Free;
  end;
end;

procedure WriteText(const FN, S: string);
var
  ss: TStringStream;
  tmp: string;
begin
  ss := TStringStream.Create(S);
  try
    tmp := FN + '.' + IntToStr(GetProcessID) + '.tmp';   // mỗi tiến trình một tệp tạm – không ghi chồng nhau
    ss.SaveToFile(tmp);
    // không xoá bản cũ trước (mất điện / app bị tắt giữa lúc xoá và đổi tên → mất cài đặt, lịch sử dọn)
    if not ReplaceFileWith(tmp, FN) then
      raise EWriteError.CreateFmt('cannot replace %s', [FN]);   {noi18n}
  finally
    ss.Free;
  end;
end;

procedure LoadList(O: TJSONObject; const Name: string; L: TStrings);
var
  a: TJSONData;
  i: Integer;
begin
  L.Clear;
  a := O.Find(Name);
  if a is TJSONArray then
    for i := 0 to TJSONArray(a).Count - 1 do
      L.Add(TJSONArray(a).Items[i].AsString);
end;

function ListJson(L: TStrings): TJSONArray;
var
  i: Integer;
begin
  Result := TJSONArray.Create;
  for i := 0 to L.Count - 1 do
    Result.Add(L[i]);
end;

procedure TStore.Load;
var
  j: TJSONData;
  o: TJSONObject;
  st: TSettings;
begin
  st := Settings;
  j := ReadJson(DataDir + 'settings.json');
  if j is TJSONObject then
  begin
    o := TJSONObject(j);
    st.Lang := o.Get('lang', st.Lang);
    st.Zoom := o.Get('zoom', st.Zoom);
    st.ShowPromo := o.Get('showPromo', st.ShowPromo);
    st.Anim := o.Get('anim', st.Anim);
    st.AutoUpdate := o.Get('autoUpdate', st.AutoUpdate);
    st.AutoInstall := o.Get('autoInstall', st.AutoInstall);
    st.LastUpdCheck := o.Get('lastUpdCheck', st.LastUpdCheck);
    st.LastRulesCheck := o.Get('lastRulesCheck', st.LastRulesCheck);
    st.XMenuOff := o.Get('xmenuOff', st.XMenuOff);
    st.SafeKeepDay := o.Get('safeKeepDay', st.SafeKeepDay);
    st.SkipVersion := o.Get('skipVersion', st.SkipVersion);
    st.UpdLatest := o.Get('updLatest', st.UpdLatest);
    st.UpdPub := o.Get('updPub', st.UpdPub);
    st.Proxy := o.Get('proxy', st.Proxy);
    st.RulesAutoUpdate := o.Get('rulesAutoUpdate', st.RulesAutoUpdate);
    st.CleanMode := o.Get('cleanMode', st.CleanMode);
    st.QuarantineDays := o.Get('quarantineDays', st.QuarantineDays);
    LoadList(o, 'excludes', st.Excludes);
    LoadList(o, 'selected', st.Selected);
    LoadList(o, 'unselected', st.Unselected);
    LoadList(o, 'aiDirs', st.AiDirs);
    LoadList(o, 'zaloDirs', st.ZaloDirs);
    LoadList(o, 'zaloNames', st.ZaloNames);
    st.SchedOn := o.Get('schedOn', st.SchedOn);
    st.SchedKind := o.Get('schedKind', st.SchedKind);
    st.SchedDay := o.Get('schedDay', st.SchedDay);
    st.SchedHour := o.Get('schedHour', st.SchedHour);
    st.SchedIdle := o.Get('schedIdle', st.SchedIdle);
    st.SchedAc := o.Get('schedAc', st.SchedAc);
    st.SchedFreePct := o.Get('schedFreePct', st.SchedFreePct);
    st.McpWrite := o.Get('mcpWrite', st.McpWrite);
    st.ReportClean := o.Get('reportClean', False);
    st.ReportOrg := o.Get('reportOrg', '');
    st.LastScanBytes := o.Get('lastScanBytes', Int64(0));
    st.LastScanAt := o.Get('lastScanAt', 0.0);
  end;
  j.Free;
  if (st.QuarantineDays < 1) or (st.QuarantineDays > 90) then
    st.QuarantineDays := 7;
  // chính sách của tổ chức (GPO / Intune) đè lên cài đặt người dùng – đọc lại mỗi lần nạp
  LoadPolicy;
  FUserMode := st.CleanMode;
  FUserDays := st.QuarantineDays;
  FUserExcl := st.Excludes.Text;
  ApplyPolicy(st);
  LoadRuns;
end;

{ danh sách loại trừ để lưu: bỏ dòng do chính sách thêm (trừ khi người dùng vốn đã có) }
function TStore.UserExcludes(L: TStrings): TStrings;
var
  orig: TStringList;
  x, e: string;
  fromPol: Boolean;
begin
  Result := TStringList.Create;
  orig := TStringList.Create;
  try
    orig.Text := FUserExcl;
    for x in L do
    begin
      fromPol := False;
      if Policy.Loaded then
        for e in Policy.Excludes do
          if SameText(ExcludeTrailingPathDelimiter(Trim(e)), ExcludeTrailingPathDelimiter(Trim(x))) then
            fromPol := True;
      if not fromPol or (orig.IndexOf(x) >= 0) then
        Result.Add(x);
    end;
  finally
    orig.Free;
  end;
end;

procedure TStore.Save;
var
  ux: TStrings;
  o: TJSONObject;
  st: TSettings;
begin
  st := Settings;
  o := TJSONObject.Create;
  try
    o.Add('lang', st.Lang);
    o.Add('zoom', st.Zoom);
    o.Add('showPromo', st.ShowPromo);
    o.Add('anim', st.Anim);
    o.Add('autoUpdate', st.AutoUpdate);
    o.Add('autoInstall', st.AutoInstall);
    o.Add('lastUpdCheck', st.LastUpdCheck);
    o.Add('lastRulesCheck', st.LastRulesCheck);
    o.Add('xmenuOff', st.XMenuOff);
    o.Add('safeKeepDay', st.SafeKeepDay);
    o.Add('skipVersion', st.SkipVersion);
    o.Add('updLatest', st.UpdLatest);
    o.Add('updPub', st.UpdPub);
    o.Add('proxy', st.Proxy);
    o.Add('rulesAutoUpdate', st.RulesAutoUpdate);
    o.Add('cleanMode', IfThen(Policy.Loaded and (Policy.CleanMode >= 0), FUserMode, st.CleanMode));
    o.Add('quarantineDays', IfThen(Policy.Loaded and (Policy.QuarantineDays >= 0), FUserDays, st.QuarantineDays));
    ux := UserExcludes(st.Excludes);
    try
      o.Add('excludes', ListJson(ux));
    finally
      ux.Free;
    end;
    o.Add('selected', ListJson(st.Selected));
    o.Add('unselected', ListJson(st.Unselected));
    o.Add('aiDirs', ListJson(st.AiDirs));
    o.Add('zaloDirs', ListJson(st.ZaloDirs));
    o.Add('zaloNames', ListJson(st.ZaloNames));
    o.Add('schedOn', st.SchedOn);
    o.Add('schedKind', st.SchedKind);
    o.Add('schedDay', st.SchedDay);
    o.Add('schedHour', st.SchedHour);
    o.Add('schedIdle', st.SchedIdle);
    o.Add('schedAc', st.SchedAc);
    o.Add('schedFreePct', st.SchedFreePct);
    o.Add('mcpWrite', st.McpWrite);
    o.Add('reportClean', st.ReportClean);
    o.Add('reportOrg', st.ReportOrg);
    o.Add('lastScanBytes', st.LastScanBytes);
    o.Add('lastScanAt', st.LastScanAt);
    try
      WriteText(DataDir + 'settings.json', o.FormatJSON);
    except
      // thư mục chỉ đọc – bỏ qua
    end;
  finally
    o.Free;
  end;
end;

function TStore.ReadRunsFile: TRunArray;
var
  j: TJSONData;
  a: TJSONArray;
  i: Integer;
  r: TRunInfo;
  o: TJSONObject;
begin
  Result := nil;
  j := ReadJson(DataDir + 'runs.json');
  try
    FRunsBad := not (j is TJSONArray) and (FileSizeOf(DataDir + 'runs.json') > 2);
    if not (j is TJSONArray) then
      Exit;
    a := TJSONArray(j);
    for i := 0 to a.Count - 1 do
    begin
      if not (a.Items[i] is TJSONObject) then
        Continue;
      o := a.Objects[i];
      r := Default(TRunInfo);
      r.Id := o.Get('id', '');
      r.At := o.Get('at', 0.0);
      r.Source := o.Get('source', 'gui');
      r.Rules := o.Get('rules', '');
      r.Files := o.Get('files', Int64(0));
      r.Bytes := o.Get('bytes', Int64(0));
      r.Freed := o.Get('freed', Int64(0));
      r.Quarantined := o.Get('quarantined', Int64(0));
      r.Failed := o.Get('failed', 0);
      r.Undone := o.Get('undone', False);
      r.Purged := o.Get('purged', False);
      r.Log := o.Get('log', '');
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := r;
    end;
  finally
    j.Free;
  end;
end;

procedure TStore.LoadRuns;
begin
  Runs := ReadRunsFile;
end;

procedure TStore.WriteRunsFile(const R: TRunArray);
var
  arr: TJSONArray;
  o: TJSONObject;
  i: Integer;
begin
  // runs.json đọc hỏng (ghi dở, sửa tay…) → giữ lại bản đó trước khi ghi đè bằng danh sách ngắn hơn
  if FRunsBad then
  begin
    SysUtils.RenameFile(DataDir + 'runs.json', DataDir + 'runs.json.bad-' + FormatDateTime('yyyymmdd-hhnnss', Now));   {noi18n}
    FRunsBad := False;
  end;
  arr := TJSONArray.Create;
  try
    // giữ 200 lần gần nhất
    for i := Max(0, Length(R) - 200) to High(R) do
    begin
      o := TJSONObject.Create;
      o.Add('id', R[i].Id);
      o.Add('at', Double(R[i].At));
      o.Add('source', R[i].Source);
      o.Add('rules', R[i].Rules);
      o.Add('files', R[i].Files);
      o.Add('bytes', R[i].Bytes);
      o.Add('freed', R[i].Freed);
      o.Add('quarantined', R[i].Quarantined);
      o.Add('failed', R[i].Failed);
      o.Add('undone', R[i].Undone);
      o.Add('purged', R[i].Purged);
      o.Add('log', R[i].Log);
      arr.Add(o);
    end;
    try
      WriteText(DataDir + 'runs.json', arr.FormatJSON);
    except
    end;
  finally
    arr.Free;
  end;
end;

procedure TStore.SaveRuns;
begin
  WriteRunsFile(Runs);
end;

{ luồng nền (dọn, hoàn tác, xả…) chỉ đọc-sửa-ghi TỆP runs.json trong khoá – không đụng Store.Runs (mảng của luồng giao diện:
  giao diện đọc nó không khoá; thay mảng giữa chừng → lỗi truy cập / danh sách lệch). Giao diện tự LoadRuns khi việc nền xong. }
procedure TStore.AddRun(const R: TRunInfo);
var
  a: TRunArray;
  k: Integer;
begin
  Lock;
  try
    a := ReadRunsFile;
    // lần dọn đã được khôi phục từ kho cách ly (app tắt giữa chừng) rồi chạy xong: thay bản ghi cũ
    k := RunIndexIn(a, R.Id);
    if k >= 0 then
      a[k] := R
    else
    begin
      SetLength(a, Length(a) + 1);
      a[High(a)] := R;
    end;
    WriteRunsFile(a);
  finally
    Unlock;
  end;
end;

function RunIndexIn(const A: TRunArray; const Id: string): Integer;
var
  i: Integer;
begin
  for i := 0 to High(A) do
    if A[i].Id = Id then
      Exit(i);
  Result := -1;
end;

function TStore.PatchRun(const Id: string; QuarDelta, FreedDelta: Int64; SetUndone, SetPurged: Boolean): Boolean;
var
  a: TRunArray;
  k: Integer;
begin
  Result := False;
  Lock;
  try
    a := ReadRunsFile;
    k := RunIndexIn(a, Id);
    if k < 0 then
      Exit;
    a[k].Quarantined := Max(0, a[k].Quarantined + QuarDelta);
    Inc(a[k].Freed, FreedDelta);
    if SetUndone then
      a[k].Undone := True;
    if SetPurged then
      a[k].Purged := True;
    WriteRunsFile(a);
    Result := True;
  finally
    Unlock;
  end;
end;

function TStore.HasRunInFile(const Id: string): Boolean;
begin
  Lock;
  try
    Result := RunIndexIn(ReadRunsFile, Id) >= 0;
  finally
    Unlock;
  end;
end;

function TStore.RunIndex(const Id: string): Integer;
var
  i: Integer;
begin
  for i := 0 to High(Runs) do
    if Runs[i].Id = Id then
      Exit(i);
  Result := -1;
end;

function TStore.RuleSelected(const Id: string; DefaultOn: Boolean): Boolean;
begin
  if DefaultOn then
    Result := Settings.Unselected.IndexOf(Id) < 0
  else
    Result := Settings.Selected.IndexOf(Id) >= 0;
end;

procedure TStore.SetRuleSelected(const Id: string; On, DefaultOn: Boolean);
var
  i: Integer;
begin
  i := Settings.Selected.IndexOf(Id);
  if i >= 0 then
    Settings.Selected.Delete(i);
  i := Settings.Unselected.IndexOf(Id);
  if i >= 0 then
    Settings.Unselected.Delete(i);
  if On and not DefaultOn then
    Settings.Selected.Add(Id)
  else if (not On) and DefaultOn then
    Settings.Unselected.Add(Id);
end;

function TStore.ZaloName(const AccId: string): string;
begin
  Result := Settings.ZaloNames.Values[AccId];
end;

function AuditFile: string;
begin
  Result := DataDir + 'audit.log';
end;

procedure AuditLog(const Action, Detail: string);
var
  f: TextFile;
  u: string;
begin
  u := GetEnvironmentVariable('USERNAME');
  if u = '' then
    u := GetEnvironmentVariable('USER');
  try
    ForceDirectories(DataDir);
    AssignFile(f, AuditFile);
    if FileExists(AuditFile) then
      Append(f)
    else
      Rewrite(f);
    try
      WriteLn(f, FormatDateTime('yyyy-mm-dd hh:nn:ss', Now), #9, u, #9, Action, #9, Detail);
    finally
      CloseFile(f);
    end;
  except
    // nhật ký không được làm hỏng thao tác chính
  end;
end;

function NewRunId: string;
var
  base: string;
  n: Integer;
begin
  // duy nhất kể cả khi 2 lần dọn trong cùng một giây (CLI / lịch / MCP): thêm -2, -3…
  base := FormatDateTime('yyyymmdd"-"hhnnss', Now);
  Result := base;
  n := 1;
  while (Store.RunIndex(Result) >= 0) or DirectoryExists(DataDir + 'quarantine' + PathDelim + Result) or
    FileExists(DataDir + 'clean-log' + PathDelim + Result + '.csv') do
  begin
    Inc(n);
    Result := base + '-' + IntToStr(n);
  end;
end;

function TotalFreed: Int64;
var
  i: Integer;
begin
  Result := 0;
  if Store = nil then
    Exit;
  for i := 0 to High(Store.Runs) do
    if not Store.Runs[i].Undone then
      Inc(Result, Store.Runs[i].Bytes);
end;

initialization
  Store := TStore.Create;

finalization
  FreeAndNil(Store);

end.
