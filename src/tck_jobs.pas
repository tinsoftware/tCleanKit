{ tCleanKit – việc dùng chung cho dòng lệnh, lịch tự động và MCP: chọn quy tắc, quét đồng bộ, bảng kết quả (chữ /
  markdown / JSON), tình trạng ổ đĩa, kế hoạch dọn có mã xác nhận (MCP 2 bước). Không phụ thuộc LCL. }
unit tck_jobs;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson, tck_rules, tck_scan;

type
  TDiskInfo = record
    Path: string;
    Free, Total: Int64;
  end;
  TDiskInfos = array of TDiskInfo;

{ chỉ số quy tắc sẽ quét: Ids rỗng → các quy tắc người dùng đang chọn; OnlySafe → chỉ mức An toàn.
  Quy tắc Pro (máy chủ) bỏ khi chưa có Pro; Skipped nhận lý do bỏ (id: lý do) }
function PickRules(const Ids: TStringArray; OnlySafe: Boolean; Skipped: TStrings): TIntegerArray;
{ quét đồng bộ (CLI / MCP); kết quả thuộc người gọi – FreeResults khi xong }
function ScanSync(const Idx: TIntegerArray): TRuleResults;
{ đánh dấu Selected theo lựa chọn người dùng (Ids rỗng) hoặc theo Ids }
procedure ApplySelection(const R: TRuleResults; const Ids: TStringArray);
function ResultsText(const R: TRuleResults): string;
function ResultsMarkdown(const R: TRuleResults): string;
function ResultsJson(const R: TRuleResults): TJSONObject;
function Disks: TDiskInfos;
function DiskText(Md: Boolean): string;
{ % trống của ổ hệ thống (-1 = không đo được) }
function SystemFreePct: Integer;
{ kế hoạch dọn cho MCP: lưu DataDir/mcp-plan.json, trả mã xác nhận 6 chữ số (hết hạn sau 10 phút) }
function SavePlan(const R: TRuleResults): string;
{ kiểm tra mã – trả danh sách id quy tắc của kế hoạch ('' nếu sai / hết hạn) }
function CheckPlan(const Code: string; out Ids: TStringArray): Boolean;
procedure ClearPlan;
function SplitIds(const S: string): TStringArray;

implementation

uses
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  StrUtils, Math, DateUtils, jsonparser, tck_sys, tck_i18n, tck_model, tck_pro, tck_clean;

function SplitIds(const S: string): TStringArray;
var
  p: string;
begin
  Result := nil;
  for p in S.Split([',', ' ', ';']) do
    if Trim(p) <> '' then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := Trim(p);
    end;
end;

function InIds(const Id: string; const Ids: TStringArray): Boolean;
var
  x: string;
begin
  for x in Ids do
    if SameText(x, Id) or SameText(x, Rules[RuleIndex(Id)].Group) then
      Exit(True);
  Result := False;
end;

function PickRules(const Ids: TStringArray; OnlySafe: Boolean; Skipped: TStrings): TIntegerArray;
var
  i: Integer;
  r: TRule;
  want: Boolean;
begin
  Result := nil;
  for i in ApplicableIdx do
  begin
    r := Rules[i];
    if Length(Ids) > 0 then
      want := InIds(r.Id, Ids)
    else
      want := Store.RuleSelected(r.Id, r.DefaultOn);
    if not want then
      Continue;
    if OnlySafe and (r.Risk > 0) then
    begin
      if Skipped <> nil then
        Skipped.Add(r.Id + ': ' + _('không phải mức An toàn'));
      Continue;
    end;
    if r.Pro and not ProAllowed(pfServer) then
    begin
      if Skipped <> nil then
        Skipped.Add(r.Id + ': ' + ProLockedMsg(pfServer));
      Continue;
    end;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := i;
  end;
end;

function ScanSync(const Idx: TIntegerArray): TRuleResults;
var
  job: TScanJob;
  opt: TScanOptions;
begin
  job := TScanJob.Create;
  try
    opt := Default(TScanOptions);
    opt.Excludes := Store.Settings.Excludes;
    job.Run(Idx, opt);
    Result := job.Results;
    job.Results := nil;
  finally
    job.Free;
  end;
end;

procedure ApplySelection(const R: TRuleResults; const Ids: TStringArray);
var
  x: TRuleResult;
begin
  for x in R do
    if Length(Ids) > 0 then
      x.Selected := InIds(x.Rule.Id, Ids)
    else
      x.Selected := Store.RuleSelected(x.Rule.Id, x.Rule.DefaultOn);
end;

function SizeText(R: TRuleResult): string;
begin
  if R.Rule.Kind = rkReport then
    Result := HumanBytes(R.Bytes) + ' (' + _('chỉ báo') + ')'
  else if R.Bytes < 0 then
    Result := _('chưa rõ')
  else
    Result := HumanBytes(R.Bytes);
end;

function StateText(R: TRuleResult): string;
begin
  Result := '';
  if R.NeedAdmin then
    Result := _('cần quyền quản trị')
  else if R.Running <> '' then
    Result := Format(_('đóng %s trước'), [R.Running])
  else if R.Note <> '' then
    Result := R.Note;
end;

function PadU(const S: string; W: Integer): string;
begin
  Result := S;
  while Length(UTF8Decode(Result)) < W do
    Result := Result + ' ';
end;

function UCopy(const S: string; N: Integer): string;
begin
  Result := UTF8Encode(Copy(UTF8Decode(S), 1, N));
end;

function ResultsText(const R: TRuleResults): string;
var
  x: TRuleResult;
  sl: TStringList;
begin
  sl := TStringList.Create;
  try
    sl.Add(PadU(_('Mã'), 22) + PadU(_('Mục'), 36) + PadU(_('Mức'), 12) + PadU(_('Dung lượng'), 14) + PadU(_('Tệp'), 8) +
      _('Ghi chú'));
    for x in R do
    begin
      if not x.Available and (x.Bytes <= 0) and (x.Note = '') then
        Continue;
      sl.Add(PadU(IfThen(x.Selected, '* ', '  ') + x.Rule.Id, 22) + PadU(UCopy(RuleName(x.Rule), 34), 36) +
        PadU(RiskName(x.Rule.Risk), 12) + PadU(SizeText(x), 14) + PadU(IntToStr(x.Count), 8) + StateText(x));
    end;
    sl.Add('');
    sl.Add(Format(_('Tổng có thể dọn (mục đánh dấu *): %s · %d tệp'), [HumanBytes(TotalBytes(R, True)),
      TotalFiles(R, True)]));
    Result := sl.Text;
  finally
    sl.Free;
  end;
end;

function ResultsMarkdown(const R: TRuleResults): string;
var
  x: TRuleResult;
begin
  Result := '| id | ' + _('Mục') + ' | ' + _('Mức') + ' | ' + _('Dung lượng') + ' | ' + _('Tệp') + ' | ' + _('Chọn') +
    ' | ' + _('Ghi chú') + ' |' + LineEnding + '|---|---|---|---|---|---|---|' + LineEnding;
  for x in R do
  begin
    if not x.Available and (x.Bytes <= 0) and (x.Note = '') then
      Continue;
    Result := Result + '| ' + x.Rule.Id + ' | ' + RuleName(x.Rule) + ' | ' + RiskName(x.Rule.Risk) + ' | ' +
      SizeText(x) + ' | ' + IntToStr(x.Count) + ' | ' + IfThen(x.Selected, 'x', '') + ' | ' + StateText(x) + ' |' +
      LineEnding;
  end;
  Result := Result + LineEnding + Format(_('Tổng có thể dọn (mục đã chọn): %s · %d tệp'),
    [HumanBytes(TotalBytes(R, True)), TotalFiles(R, True)]);
end;

function ResultsJson(const R: TRuleResults): TJSONObject;
var
  a: TJSONArray;
  o: TJSONObject;
  x: TRuleResult;
begin
  a := TJSONArray.Create;
  for x in R do
  begin
    o := TJSONObject.Create;
    o.Add('id', x.Rule.Id);
    o.Add('group', x.Rule.Group);
    o.Add('name', RuleName(x.Rule));
    o.Add('risk', x.Rule.Risk);
    o.Add('kind', KindName(x.Rule.Kind));
    o.Add('bytes', x.Bytes);
    o.Add('files', x.Count);
    o.Add('available', x.Available);
    o.Add('selected', x.Selected);
    o.Add('needAdmin', x.NeedAdmin);
    o.Add('running', x.Running);
    o.Add('note', x.Note);
    a.Add(o);
  end;
  Result := TJSONObject.Create;
  Result.Add('app', 'tCleanKit');
  Result.Add('time', NowStamp);
  Result.Add('totalSelectedBytes', TotalBytes(R, True));
  Result.Add('rules', a);
end;

function Disks: TDiskInfos;

  procedure Add(const P: string);
  var
    d: TDiskInfo;
  begin
    d.Path := P;
    d.Free := DiskFreeOf(P, d.Total);
    if (d.Free < 0) or (d.Total <= 0) then
      Exit;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := d;
  end;

{$IFDEF WINDOWS}
var
  c: Char;
  m: DWORD;
{$ENDIF}
begin
  Result := nil;
  {$IFDEF WINDOWS}
  m := GetLogicalDrives;
  for c := 'C' to 'Z' do
    if (m and (1 shl (Ord(c) - Ord('A')))) <> 0 then
      if GetDriveTypeA(PChar(c + ':\')) = DRIVE_FIXED then
        Add(c + ':\');
  {$ELSE}
  Add('/');
  Add(HomeDir);
  // cùng một phân vùng → bỏ bản trùng
  if (Length(Result) = 2) and (Result[0].Total = Result[1].Total) and (Abs(Result[0].Free - Result[1].Free) < 1048576) then
    SetLength(Result, 1);
  {$ENDIF}
end;

function SystemFreePct: Integer;
var
  t, f: Int64;
begin
  {$IFDEF WINDOWS}
  f := DiskFreeOf(EnvUtf8('SystemDrive') + '\', t);
  {$ELSE}
  f := DiskFreeOf('/', t);
  {$ENDIF}
  if (f < 0) or (t <= 0) then
    Result := -1
  else
    Result := Round(f * 100 / t);
end;

function DiskText(Md: Boolean): string;
var
  d: TDiskInfo;
  pct: Integer;
begin
  Result := '';
  if Md then
    Result := '| ' + _('Ổ đĩa') + ' | ' + _('Còn trống') + ' | ' + _('Tổng') + ' | % |' + LineEnding +
      '|---|---|---|---|' + LineEnding;
  for d in Disks do
  begin
    pct := Round(d.Free * 100 / d.Total);
    if Md then
      Result := Result + Format('| %s | %s | %s | %d%% |', [d.Path, HumanBytes(d.Free), HumanBytes(d.Total), pct]) +
        LineEnding
    else
      Result := Result + Format(_('%s  còn trống %s / %s (%d%%)'), [d.Path, HumanBytes(d.Free), HumanBytes(d.Total),
        pct]) + LineEnding;
  end;
  Result := Result + Format(_('Đang cách ly: %s'), [HumanBytes(QuarantineBytes)]);
end;

function PlanFile: string;
begin
  Result := DataDir + 'mcp-plan.json';
end;

function SavePlan(const R: TRuleResults): string;
var
  o: TJSONObject;
  a: TJSONArray;
  x: TRuleResult;
  sl: TStringList;
begin
  Randomize;
  Result := Format('%.6d', [Random(1000000)]);
  a := TJSONArray.Create;
  for x in R do
    if x.Selected and x.Available and (x.Rule.Kind <> rkReport) then
      a.Add(x.Rule.Id);
  o := TJSONObject.Create;
  sl := TStringList.Create;
  try
    o.Add('code', Result);
    o.Add('expires', Double(IncMinute(Now, 10)));
    o.Add('rules', a);
    sl.Text := o.AsJSON;
    sl.SaveToFile(PlanFile);
  finally
    o.Free;
    sl.Free;
  end;
end;

function CheckPlan(const Code: string; out Ids: TStringArray): Boolean;
var
  j: TJSONData;
  sl: TStringList;
  a: TJSONArray;
  i: Integer;
begin
  Ids := nil;
  Result := False;
  if not FileExists(PlanFile) then
    Exit;
  sl := TStringList.Create;
  try
    sl.LoadFromFile(PlanFile);
    try
      j := GetJSON(sl.Text);
    except
      Exit;
    end;
    try
      if not (j is TJSONObject) then
        Exit;
      if (TJSONObject(j).Get('code', '') <> Trim(Code)) or (Trim(Code) = '') then
        Exit;
      if TJSONObject(j).Get('expires', 0.0) < Now then
        Exit;
      if TJSONObject(j).Find('rules') is TJSONArray then
      begin
        a := TJSONArray(TJSONObject(j).Find('rules'));
        SetLength(Ids, a.Count);
        for i := 0 to a.Count - 1 do
          Ids[i] := a.Strings[i];
      end;
      Result := Length(Ids) > 0;
    finally
      j.Free;
    end;
  finally
    sl.Free;
  end;
end;

procedure ClearPlan;
begin
  SysUtils.DeleteFile(PlanFile);
end;

end.
