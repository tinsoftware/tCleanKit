{ tCleanKit – báo cáo dọn dẹp (Lịch sử & cách ly › Xuất báo cáo, dòng lệnh --report).
  HTML một trang (mở bằng trình duyệt, in ra PDF được) và CSV (từng mục dọn của từng lần dọn).
  Số liệu lấy từ lịch sử (runs.json) + nhật ký CSV của mỗi lần dọn – không quét lại, không đụng ổ đĩa.
  Báo cáo sạch (Pro – docs/tGKIT.md): chặn lúc ghi tệp qua ProClean(Clean) – bỏ tên, logo, chân trang, metadata tCleanKit,
  chỉ giữ tên đơn vị của người dùng. Bản miễn phí vẫn xuất được, luôn có thương hiệu tCleanKit. Không phụ thuộc LCL. }
unit tck_report;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, tck_model;

type
  TReportFmt = (rfHtml, rfCsv);
  { tổng một mục (quy tắc) trong nhật ký dọn: Ok = có dòng thành công; Failed = tệp đang dùng / lệnh lỗi;
    Skipped = bỏ qua vì ứng dụng đang mở }
  TRuleSum = record
    Id: string;
    Files: Int64;
    Bytes: Int64;
    Failed, Skipped: Integer;
    Ok: Boolean;
  end;
  TRuleSums = array of TRuleSum;

{ đọc nhật ký CSV của một lần dọn (time,action,rule,path,size,result) → tổng từng mục, theo thứ tự gặp }
function RuleSums(const LogFile: string): TRuleSums;

{ Ghi báo cáo các lần dọn Runs vào FileName. Clean = muốn báo cáo sạch (chỉ có hiệu lực khi Pro). Org = tên đơn vị (có thể trống). }
function WriteCleanReport(const Runs: TRunArray; const FileName: string; Fmt: TReportFmt; Clean: Boolean;
  const Org: string; out Err: string): Boolean;
{ .csv → rfCsv, còn lại rfHtml }
function ReportFmtOf(const FileName: string): TReportFmt;
{ tên gợi ý: tCleanKit-bao-cao-20261216.html (báo cáo sạch: bao-cao-don-dep-…) }
function ReportDefaultName(Fmt: TReportFmt; Clean: Boolean): string;
{ nguồn của lần dọn: tay · tự động · dòng lệnh · trợ lý AI }
function RunSourceName(const R: TRunInfo): string;
{ tình trạng: đã hoàn tác · đã xả cách ly · hoàn tác được · xong }
function RunStatusName(const R: TRunInfo): string;

{ một dòng CSV của nhật ký dọn (time,action,rule,path,size,result) – dùng chung với tck_restore }
function SplitCsv(const L: string): TStringArray;

implementation

uses
  Classes, StrUtils, tck_sys, tck_i18n, tck_brand, tck_pro, tck_rules;


function ReportFmtOf(const FileName: string): TReportFmt;
begin
  if SameText(ExtractFileExt(FileName), '.csv') then   {noi18n}
    Result := rfCsv
  else
    Result := rfHtml;
end;

function ReportDefaultName(Fmt: TReportFmt; Clean: Boolean): string;
begin
  Result := IfThen(ProClean(Clean), 'bao-cao-don-dep-', AppName + '-bao-cao-') + FormatDateTime('yyyymmdd', Now) +   {noi18n}
    IfThen(Fmt = rfCsv, '.csv', '.html');   {noi18n}
end;

function RunSourceName(const R: TRunInfo): string;
begin
  if R.Source = 'auto' then   {noi18n}
    Result := _('tự động')
  else if R.Source = 'cli' then   {noi18n}
    Result := _('dòng lệnh')
  else if R.Source = 'mcp' then   {noi18n}
    Result := _('trợ lý AI')
  else if R.Source = 'interrupted' then   {noi18n}
    Result := _('bị ngắt giữa chừng')
  else
    Result := _('tay');
end;

function RunStatusName(const R: TRunInfo): string;
begin
  if R.Undone then
    Result := _('đã hoàn tác')
  else if R.Purged then
    Result := _('đã xả cách ly')
  else if R.Quarantined > 0 then
    Result := _('hoàn tác được')
  else
    Result := _('xong');
end;

{ ---------- đọc nhật ký CSV: time,action,rule,path,size,result ---------- }

function SplitCsv(const L: string): TStringArray;
var
  i, n: Integer;
  cur: string;
  q: Boolean;
begin
  Result := nil;
  cur := '';
  q := False;
  i := 1;
  n := Length(L);
  while i <= n do
  begin
    if q then
    begin
      if L[i] = '"' then
      begin
        if (i < n) and (L[i + 1] = '"') then
        begin
          cur := cur + '"';
          Inc(i);
        end
        else
          q := False;
      end
      else
        cur := cur + L[i];
    end
    else if L[i] = '"' then
      q := True
    else if L[i] = ',' then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := cur;
      cur := '';
    end
    else
      cur := cur + L[i];
    Inc(i);
  end;
  SetLength(Result, Length(Result) + 1);
  Result[High(Result)] := cur;
end;

{ tổng theo từng quy tắc của một lần dọn (chỉ thao tác thành công; bỏ qua 'skip') }
function RuleSums(const LogFile: string): TRuleSums;
var
  sl: TStringList;
  i, k: Integer;
  f: TStringArray;
begin
  Result := nil;
  if (LogFile = '') or not FileExists(LogFile) then
    Exit;
  sl := TStringList.Create;
  try
    try
      sl.LoadFromFile(LogFile);
    except
      Exit;
    end;
    for i := 1 to sl.Count - 1 do
    begin
      f := SplitCsv(sl[i]);
      if (Length(f) < 6) or (f[2] = '') or (f[5] = 'gone') then   {noi18n}
        Continue;
      k := High(Result);
      while (k >= 0) and (Result[k].Id <> f[2]) do
        Dec(k);
      if k < 0 then
      begin
        SetLength(Result, Length(Result) + 1);
        k := High(Result);
        Result[k].Id := f[2];
        Result[k].Files := 0;
        Result[k].Bytes := 0;
        Result[k].Failed := 0;
        Result[k].Skipped := 0;
        Result[k].Ok := False;
      end;
      if f[1] = 'skip' then   {noi18n}
        Inc(Result[k].Skipped)
      else if f[5] <> 'ok' then   {noi18n}
        Inc(Result[k].Failed)
      else
      begin
        Result[k].Ok := True;
        if f[1] <> 'command' then   {noi18n}
          Inc(Result[k].Files);
        Inc(Result[k].Bytes, StrToInt64Def(f[4], 0));
      end;
    end;
  finally
    sl.Free;
  end;
end;

procedure RuleLabel(const Id: string; out Group, Name: string);
var
  i: Integer;
begin
  i := RuleIndex(Id);
  if i >= 0 then
  begin
    Group := GroupName(Rules[i].Group);
    Name := RuleName(Rules[i]);
  end
  else if Id = LEFTOVER_RULE then
  begin
    Group := _('Phần mềm');
    Name := _('Tệp còn sót sau khi gỡ phần mềm');
  end
  else if Id = DEVJUNK_RULE then
  begin
    Group := _('Lập trình');
    Name := _('Thư mục dựng lại được của dự án');
  end
  else
  begin
    Group := '';
    Name := Id;
  end;
end;

function HostLabel: string;
var
  o: string;
begin
  {$IFDEF WINDOWS}
  Result := GetEnvironmentVariable('COMPUTERNAME');   {noi18n}
  {$ELSE}
  Result := '';
  if FileExists('/etc/hostname') then   {noi18n}
    with TStringList.Create do
    try
      try
        LoadFromFile('/etc/hostname');   {noi18n}
        if Count > 0 then
          Result := Trim(Strings[0]);
      except
      end;
    finally
      Free;
    end;
  if (Result = '') and (FindTool('hostname') <> '') and   {noi18n}
    (RunCapture(FindTool('hostname'), [], o, 5000) = 0) then   {noi18n}
    Result := Trim(o);
  {$ENDIF}
end;

function OsLabel: string;
begin
  case OSName of
    'windows': Result := 'Windows';   {noi18n}
    'macos': Result := 'macOS';   {noi18n}
  else
    Result := 'Linux';   {noi18n}
  end;
end;

{ ngày giờ luôn dạng dd/mm/yyyy (không theo dấu phân cách của locale – C.UTF-8 ra dd-mm-yyyy) }
function DT(const Fmt: string; D: TDateTime): string;
var
  fs: TFormatSettings;
begin
  fs := DefaultFormatSettings;
  fs.DateSeparator := '/';
  fs.TimeSeparator := ':';
  Result := FormatDateTime(Fmt, D, fs);
end;

function H(const S: string): string;
begin
  Result := StringReplace(S, '&', '&amp;', [rfReplaceAll]);
  Result := StringReplace(Result, '<', '&lt;', [rfReplaceAll]);
  Result := StringReplace(Result, '>', '&gt;', [rfReplaceAll]);
  Result := StringReplace(Result, '"', '&quot;', [rfReplaceAll]);
end;

function Q(const S: string): string;
begin
  Result := '"' + StringReplace(S, '"', '""', [rfReplaceAll]) + '"';
end;

{ ---------- HTML ---------- }

function BuildHtml(const Runs: TRunArray; Clean: Boolean; const Org: string): string;
const
  CSS = 'body{font-family:"Segoe UI",Roboto,"Noto Sans",Arial,sans-serif;color:#1f2937;margin:32px auto;max-width:1040px;padding:0 20px;font-size:14px}' +
    'h1{font-size:24px;margin:0}h2{font-size:17px;margin:28px 0 8px;color:#0f172a}.brand{font-weight:700;font-size:15px;color:#3d9bff}' +
    '.brand b{color:#F87171}.muted{color:#64748b}.org{font-size:15px;font-weight:600;margin-top:4px}' +
    '.tiles{display:flex;flex-wrap:wrap;gap:10px;margin:18px 0}.tile{flex:1 1 140px;border:1px solid #e2e8f0;border-radius:10px;padding:10px 14px}' +
    '.tile b{display:block;font-size:20px;color:#0f172a}.tile span{font-size:12px;color:#64748b}' +
    'table{border-collapse:collapse;width:100%;margin:6px 0 4px}th,td{text-align:left;padding:6px 8px;border-bottom:1px solid #e2e8f0;vertical-align:top}' +
    'th{background:#f1f5f9;font-weight:600;font-size:13px}td.n,th.n{text-align:right;white-space:nowrap}' +
    '.run{margin-top:18px;page-break-inside:avoid}.foot{margin-top:32px;font-size:12px;color:#94a3b8;border-top:1px solid #e2e8f0;padding-top:10px}' +
    '@media print{body{margin:0}}';   {noi18n}
var
  sb: TStringList;
  i, j: Integer;
  tb, tf, tq, tn: Int64;
  tfail: Integer;
  first, last: TDateTime;
  sums: TRuleSums;
  g, nm, title: string;
begin
  tb := 0; tf := 0; tq := 0; tn := 0; tfail := 0;
  first := 0; last := 0;
  for i := 0 to High(Runs) do
  begin
    Inc(tb, Runs[i].Bytes);
    Inc(tf, Runs[i].Freed);
    if not (Runs[i].Undone or Runs[i].Purged) then
      Inc(tq, Runs[i].Quarantined);
    Inc(tn, Runs[i].Files);
    Inc(tfail, Runs[i].Failed);
    if (first = 0) or (Runs[i].At < first) then
      first := Runs[i].At;
    if Runs[i].At > last then
      last := Runs[i].At;
  end;
  title := _('Báo cáo dọn dẹp');
  sb := TStringList.Create;
  try
    sb.Add('<!DOCTYPE html><html lang="' + IfThen(IsVi, 'vi', 'en') + '"><head><meta charset="utf-8">');   {noi18n}
    sb.Add('<meta name="viewport" content="width=device-width,initial-scale=1">');   {noi18n}
    if not Clean then
      sb.Add('<meta name="generator" content="' + H(AppName + ' ' + AppVersion) + '">');   {noi18n}
    sb.Add('<title>' + H(IfThen(Org <> '', Org + ' – ', '') + title) + '</title><style>' + CSS + '</style></head><body>');   {noi18n}
    if not Clean then
      sb.Add('<div class="brand"><b>t</b>' + H(AppNameRest) + '</div>');   {noi18n}
    sb.Add('<h1>' + H(title) + '</h1>');   {noi18n}
    if Org <> '' then
      sb.Add('<div class="org">' + H(Org) + '</div>');   {noi18n}
    sb.Add('<p class="muted">' + H(Format(_('Máy: %s · %s · từ %s đến %s · %d lần dọn'),
      [HostLabel, OsLabel, DT('dd/mm/yyyy', first), DT('dd/mm/yyyy', last), Length(Runs)])) + '</p>');   {noi18n}
    sb.Add('<div class="tiles">');   {noi18n}
    sb.Add('<div class="tile"><b>' + H(HumanBytes(tb)) + '</b><span>' + H(_('Đã dọn')) + '</span></div>');   {noi18n}
    sb.Add('<div class="tile"><b>' + H(HumanBytes(tf)) + '</b><span>' + H(_('Giải phóng ngay')) + '</span></div>');   {noi18n}
    sb.Add('<div class="tile"><b>' + H(HumanBytes(tq)) + '</b><span>' + H(_('Đang cách ly')) + '</span></div>');   {noi18n}
    sb.Add('<div class="tile"><b>' + IntToStr(tn) + '</b><span>' + H(_('Tệp')) + '</span></div>');   {noi18n}
    sb.Add('<div class="tile"><b>' + IntToStr(tfail) + '</b><span>' + H(_('Bỏ qua')) + '</span></div>');   {noi18n}
    sb.Add('</div>');   {noi18n}
    sb.Add('<h2>' + H(_('Các lần dọn')) + '</h2><table><tr><th>' + H(_('Thời gian')) + '</th><th>' + H(_('Nguồn')) +   {noi18n}
      '</th><th class="n">' + H(_('Đã dọn')) + '</th><th class="n">' + H(_('Giải phóng ngay')) + '</th><th class="n">' +   {noi18n}
      H(_('Đang cách ly')) + '</th><th class="n">' + H(_('Tệp')) + '</th><th class="n">' + H(_('Bỏ qua')) + '</th><th>' +   {noi18n}
      H(_('Tình trạng')) + '</th></tr>');   {noi18n}
    for i := High(Runs) downto 0 do
      sb.Add('<tr><td>' + DT('dd/mm/yyyy hh:nn', Runs[i].At) + '</td><td>' + H(RunSourceName(Runs[i])) +   {noi18n}
        '</td><td class="n">' + H(HumanBytes(Runs[i].Bytes)) + '</td><td class="n">' + H(HumanBytes(Runs[i].Freed)) +   {noi18n}
        '</td><td class="n">' + IfThen(Runs[i].Undone or Runs[i].Purged, '–', H(HumanBytes(Runs[i].Quarantined))) +   {noi18n}
        '</td><td class="n">' + IntToStr(Runs[i].Files) + '</td><td class="n">' + IntToStr(Runs[i].Failed) + '</td><td>' +   {noi18n}
        H(RunStatusName(Runs[i])) + '</td></tr>');   {noi18n}
    sb.Add('</table>');   {noi18n}
    sb.Add('<h2>' + H(_('Chi tiết từng lần dọn')) + '</h2>');   {noi18n}
    for i := High(Runs) downto 0 do
    begin
      sums := RuleSums(Runs[i].Log);
      sb.Add('<div class="run"><b>' + DT('dd/mm/yyyy hh:nn', Runs[i].At) + '</b> <span class="muted">· ' +   {noi18n}
        H(RunSourceName(Runs[i])) + ' · ' + H(HumanBytes(Runs[i].Bytes)) + ' · ' + H(RunStatusName(Runs[i])) + '</span>');   {noi18n}
      if Length(sums) = 0 then
        sb.Add('<p class="muted">' + H(_('Không còn nhật ký chi tiết của lần dọn này.')) + '</p>')   {noi18n}
      else
      begin
        sb.Add('<table><tr><th>' + H(_('Nhóm')) + '</th><th>' + H(_('Mục dọn')) + '</th><th class="n">' + H(_('Tệp')) +   {noi18n}
          '</th><th class="n">' + H(_('Dung lượng')) + '</th></tr>');   {noi18n}
        for j := 0 to High(sums) do
          if sums[j].Ok then
          begin
            RuleLabel(sums[j].Id, g, nm);
            sb.Add('<tr><td>' + H(g) + '</td><td>' + H(nm) + '</td><td class="n">' + IfThen(sums[j].Files > 0,   {noi18n}
              IntToStr(sums[j].Files), '–') + '</td><td class="n">' + H(HumanBytes(sums[j].Bytes)) + '</td></tr>');   {noi18n}
          end;
        sb.Add('</table>');   {noi18n}
      end;
      sb.Add('</div>');   {noi18n}
    end;
    sb.Add('<p class="muted">' + H(_('Đang cách ly: tệp được chuyển vào kho cách ly thay vì xoá, hoàn tác được tới khi xả cách ly.') + ' ' +
      _('Không đụng tài liệu, ảnh, tin nhắn, mật khẩu, cookie, lịch sử trình duyệt; không dọn registry.')) + '</p>');   {noi18n}
    if Clean then
      sb.Add('<div class="foot">' + H(Format(_('Lập lúc %s'), [DT('dd/mm/yyyy hh:nn', Now)])) + '</div>')   {noi18n}
    else
      sb.Add('<div class="foot">' + H(Format(_('Lập lúc %s bằng %s %s – %s'), [DT('dd/mm/yyyy hh:nn', Now),
        AppName, AppVersion, AppUrl])) + '</div>');   {noi18n}
    sb.Add('</body></html>');   {noi18n}
    Result := sb.Text;
  finally
    sb.Free;
  end;
end;

function QuarOf(const R: TRunInfo): Int64;
begin
  if R.Undone or R.Purged then
    Result := 0
  else
    Result := R.Quarantined;
end;

{ ---------- CSV: một dòng mỗi mục dọn của mỗi lần dọn (lần dọn không còn nhật ký: một dòng tổng) ---------- }

function BuildCsv(const Runs: TRunArray): string;
var
  sb: TStringList;
  i, j: Integer;
  sums: TRuleSums;
  g, nm, base: string;
begin
  sb := TStringList.Create;
  try
    sb.Add('run_id,time,source,status,run_bytes,run_freed,run_quarantined,run_failed,group,rule_id,rule,files,bytes');   {noi18n}
    for i := High(Runs) downto 0 do
    begin
      base := Runs[i].Id + ',' + FormatDateTime('yyyy-mm-dd hh:nn:ss', Runs[i].At) + ',' + Q(RunSourceName(Runs[i])) + ',' +   {noi18n}
        Q(RunStatusName(Runs[i])) + ',' + IntToStr(Runs[i].Bytes) + ',' + IntToStr(Runs[i].Freed) + ',' +
        IntToStr(QuarOf(Runs[i])) + ',' + IntToStr(Runs[i].Failed);
      sums := RuleSums(Runs[i].Log);
      if Length(sums) = 0 then
        sb.Add(base + ',,,,' + IntToStr(Runs[i].Files) + ',' + IntToStr(Runs[i].Bytes))   {noi18n}
      else
        for j := 0 to High(sums) do
          if sums[j].Ok then
          begin
            RuleLabel(sums[j].Id, g, nm);
            sb.Add(base + ',' + Q(g) + ',' + sums[j].Id + ',' + Q(nm) + ',' + IntToStr(sums[j].Files) + ',' + IntToStr(sums[j].Bytes));
          end;
    end;
    Result := sb.Text;
  finally
    sb.Free;
  end;
end;

function WriteCleanReport(const Runs: TRunArray; const FileName: string; Fmt: TReportFmt; Clean: Boolean;
  const Org: string; out Err: string): Boolean;
var
  s: string;
  fs: TFileStream;
const
  BOM: array[0..2] of Byte = ($EF, $BB, $BF);
begin
  Result := False;
  Err := '';
  if Length(Runs) = 0 then
  begin
    Err := _('Chưa có lần dọn nào để lập báo cáo.');
    Exit;
  end;
  // báo cáo sạch chỉ khi Pro – chặn ở đây (giao diện, dòng lệnh, cấu hình cũ không lách được)
  if Fmt = rfCsv then
    s := BuildCsv(Runs)
  else
    s := BuildHtml(Runs, ProClean(Clean), Trim(Org));
  try
    fs := TFileStream.Create(FileName, fmCreate);
    try
      if Fmt = rfCsv then
        fs.WriteBuffer(BOM, 3);   // Excel mở đúng tiếng Việt
      if s <> '' then
        fs.WriteBuffer(s[1], Length(s));
    finally
      fs.Free;
    end;
    Result := True;
  except
    on e: Exception do
      Err := e.Message;
  end;
end;

end.
