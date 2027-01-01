{ tCleanKit – bản dòng lệnh (tCleanKit-cli): quét, dọn, hoàn tác, Zalo, kho model AI, phần mềm cũ, lịch tự động, MCP.
  Cùng lõi với giao diện (tck_scan, tck_clean, tck_model) – lịch sử & cách ly dùng chung.
  Mã thoát: 0 xong · 1 lỗi · 2 sai cách dùng · 3 cần xác nhận (--yes) · 4 tính năng PRO đang khoá. }
unit tck_cli;

{$mode objfpc}{$H+}

interface

function IsCliMode: Boolean;
function RunCli: Integer;

implementation

uses
  Classes, SysUtils, StrUtils, Math, fpjson, tck_brand, tck_sys, tck_i18n, tck_rules, tck_scan, tck_model, tck_clean,
  tck_jobs, tck_zalo, tck_ai, tck_soft, tck_sched, tck_mcp, tck_update, tck_license, tck_pro, tkit_link, tck_kitlink, tck_mcpclients,
  tck_relocate, tck_compact, tck_appsize, tck_installed, tck_sysapps, tck_report, tck_projscan, tck_procs, tck_clip, tck_xmenu, tkit_browser, tck_restore,
  tck_upgready, tck_forecast, tck_sdks, tck_usbjunk, tck_policy,
  tck_browserext, tck_hijack, tck_av;

function HasOpt(const Name: string): Boolean;
var
  i: Integer;
begin
  for i := 1 to ArgCount do
    if SameText(Arg(i), Name) then
      Exit(True);
  Result := False;
end;

function OptVal(const Name: string; const Def: string = ''): string;
var
  i: Integer;
begin
  for i := 1 to ArgCount - 1 do
    if SameText(Arg(i), Name) then
      Exit(Arg(i + 1));
  Result := Def;
end;

const
  CLI_OPTS: array[0..67] of string = ('--scan', '--clean', '--auto', '--rules', '--explain', '--history', '--undo',
    '--purge', '--quarantine', '--disk', '--zalo', '--move-zalo', '--unmove-zalo', '--ai', '--ai-dups', '--ai-dedup',
    '--outdated', '--upgrade', '--schedule', '--mcp', '--mcp-config', '--capabilities', '--find-app', '--version',
    '--help', '-h', '--check-update', '--license', '--machine-id', '--activate', '--deactivate', '--rules-json',
    '--update-rules', '--paths', '--mcp-clients', '--mcp-install', '--mcp-uninstall', '--relocate', '--move',
    '--move-back', '--compact', '--uncompact', '--compact-info', '--compact-os', '--apps', '--installed', '--leftovers',
    '--system-apps', '--startup-apps', '--report', '--projects', '--running', '--clipboard', '--explorer-menu', '--browser-status',
    '--browser-install', '--browser-uninstall', '--restore', '--upgrade-ready', '--forecast', '--sdks', '--usb-junk', '--policy', '--extensions', '--browser-check', '--malware', '--malware-scan', '--malware-update');   {noi18n}

function IsCliMode: Boolean;
var
  o: string;
begin
  for o in CLI_OPTS do
    if HasOpt(o) then
      Exit(True);
  Result := False;
end;

procedure Help;
begin
  WriteLn(AppName + ' ' + AppVersion + ' – ' + _(AppTagline));
  WriteLn;
  WriteLn(_('Cách dùng:'));
  WriteLn('  tCleanKit-cli --disk                               ' + _('dung lượng các ổ đĩa, dung lượng đang cách ly'));  {noi18n}
  WriteLn('  tCleanKit-cli --scan [--rules <mã,nhóm>] [--json]  ' + _('quét rác (chỉ đọc)'));  {noi18n}
  WriteLn('  tCleanKit-cli --clean [--rules <mã,nhóm>] --yes    ' + _('dọn các mục đang chọn (thiếu --yes thì chỉ in kế hoạch)'));  {noi18n}
  WriteLn('        [--mode risk|quarantine|recycle|delete]     ' + _('cách dọn (mặc định theo Cài đặt: theo mức an toàn)'));  {noi18n}
  WriteLn('        [--safe-only] [--dry-run]                   ' + _('chỉ mục An toàn · chỉ in, không xoá'));  {noi18n}
  WriteLn('  tCleanKit-cli --auto [--if-free-below 15]          ' + _('dọn tự động (lịch): chỉ mục An toàn đang chọn'));  {noi18n}
  WriteLn('  tCleanKit-cli --rules | --explain <mã>             ' + _('danh sách quy tắc · giải thích & cách tự dọn'));  {noi18n}
  WriteLn('  tCleanKit-cli --paths <mã>                         ' + _('đường dẫn thật của quy tắc trên máy này'));  {noi18n}
  WriteLn('  tCleanKit-cli --history | --undo <mã lần dọn>      ' + _('lịch sử dọn · trả lại tệp đang cách ly'));  {noi18n}
  WriteLn('  tCleanKit-cli --restore <tên> [--to <thư mục>] [--yes]  ' + _('tìm tệp đã dọn, trả từng tệp đang cách ly (trùng tên → đặt tên mới)'));  {noi18n}
  WriteLn('  tCleanKit-cli --quarantine | --purge [mã|expired]  ' + _('xem / xả cách ly (xoá hẳn)'));  {noi18n}
  WriteLn('  tCleanKit-cli --report <tệp.html|tệp.csv> [--run <mã>] [--clean-report] [--org "<tên đơn vị>"]');  {noi18n}
  WriteLn('                                                     ' + _('báo cáo các lần dọn (--clean-report: báo cáo sạch, PRO)'));  {noi18n}
  WriteLn;
  WriteLn(_('Phần mềm:'));
  WriteLn('  --installed [--all]                                ' + _('phần mềm đã cài, dung lượng, tổng dung lượng (--all: cả thư viện / gói hệ thống trên Linux)'));  {noi18n}
  WriteLn('  --leftovers "<tên phần mềm đã gỡ>" [--publisher <nhà phát hành>] [--yes]  ' + _('tìm tệp còn sót sau khi gỡ; --yes: dọn vào cách ly'));  {noi18n}
  WriteLn('  --system-apps [--all] [--name <tên gói>]           ' + _('ứng dụng cài sẵn (Windows) kèm lời khuyên: Gỡ được · Cân nhắc · Nên giữ; --name: tra một gói'));  {noi18n}
  WriteLn('  --startup-apps                                     ' + _('ứng dụng khởi động cùng máy (chỉ xem)'));  {noi18n}
  WriteLn('  --running [--all]                                  ' + _('thời gian hoạt động, RAM, ứng dụng đang chạy (chỉ xem)'));  {noi18n}
  WriteLn('  --clipboard                                        ' + _('bảng tạm: loại / cỡ, ứng dụng đang giữ + cách sửa (không in nội dung)'));  {noi18n}
  WriteLn(_('Dung lượng:'));
  WriteLn('  --apps [--min <MB>]                                ' + _('ứng dụng chiếm nhiều chỗ (danh mục + tự phát hiện), cách giảm dung lượng'));  {noi18n}
  WriteLn('  --extensions [--junk] [--clean-junk --yes]         ' + _('tiện ích trình duyệt: nguồn cài, quyền, mục nên xem lại; dữ liệu thừa của tiện ích đã gỡ (dọn vào cách ly)'));  {noi18n}
  WriteLn('  --browser-check                                    ' + _('trình duyệt bị đổi cài đặt: công cụ tìm kiếm, trang chủ, chính sách, lối tắt, proxy, tệp hosts – chỉ xem'));  {noi18n}
  WriteLn('  --malware                                          ' + _('công cụ bảo vệ có sẵn (Microsoft Defender / ClamAV / XProtect): trạng thái, phát hiện gần đây, mục khởi động nên xem lại'));  {noi18n}
  WriteLn('  --malware-scan quick|full|<thư mục>                ' + _('quét bằng công cụ bảo vệ có sẵn – tCleanKit không tự xoá tệp'));  {noi18n}
  WriteLn('  --malware-update                                   ' + _('cập nhật định nghĩa của công cụ bảo vệ'));  {noi18n}
  WriteLn('  --sdks [--suggested]                               ' + _('runtime & SDK đã cài (.NET, Node, Python, JDK, NDK, Rust), bản nên gỡ và lệnh gỡ chính thức – chỉ xem'));  {noi18n}
  WriteLn('  --policy [template]                                ' + _('chính sách dọn của tổ chức đang áp dụng; template = in tệp mẫu policy.json'));  {noi18n}
  WriteLn('  --projects <thư mục> [--days <N>]                  ' + _('dự án lập trình: thư mục dựng lại được (node_modules, .venv…), dự án ít dùng – chỉ xem'));  {noi18n}
  WriteLn('  --upgrade-ready [--need <GB>]                      ' + _('sẵn sàng cho bản cập nhật lớn của hệ điều hành: chỗ trống, chờ khởi động lại, Windows.old…'));  {noi18n}
  WriteLn('  --forecast                                         ' + _('dự báo dung lượng: chỗ trống từng ổ thay đổi mỗi ngày, ước tính ngày đầy'));  {noi18n}
  WriteLn('  --usb-junk [<ổ / thư mục>] [--clean --yes]          ' + _('tệp ẩn do hệ điều hành tạo trên USB / thẻ nhớ (.DS_Store, ._*, Thumbs.db…)'));  {noi18n}
  WriteLn('  --relocate                                         ' + _('dữ liệu ứng dụng chuyển sang ổ khác được (kho model AI, SDK…) và nơi đang ở'));  {noi18n}
  WriteLn('  --move <mã> --to <thư mục ổ khác> --yes            ' + _('chuyển sang ổ khác, để liên kết thư mục ở chỗ cũ'));  {noi18n}
  WriteLn('  --move-back <mã> --yes                             ' + _('đưa về chỗ cũ'));  {noi18n}
  WriteLn('  --compact-info <thư mục>                           ' + _('kích thước, kích thước trên ổ đĩa, phần đã nén (Windows)'));  {noi18n}
  WriteLn('  --compact <thư mục> [--algo xpress4k|xpress8k|xpress16k|lzx] --yes  ' + _('nén thư mục (Windows, NTFS)'));  {noi18n}
  WriteLn('  --uncompact <thư mục> --yes                        ' + _('giải nén thư mục'));  {noi18n}
  WriteLn('  --compact-os [status|on|off] [--yes]               ' + _('nén hệ điều hành – Compact OS (Windows, quyền quản trị)'));  {noi18n}
  WriteLn;
  WriteLn(_('Ứng dụng, AI, phần mềm:'));
  WriteLn('  --zalo                                             ' + _('dữ liệu Zalo PC: thư mục, tài khoản, dung lượng'));  {noi18n}
  WriteLn('  --move-zalo <thư mục Zalo> --to <thư mục ổ khác>   ' + _('chuyển dữ liệu Zalo sang ổ khác (junction, Windows)'));  {noi18n}
  WriteLn('  --unmove-zalo <thư mục Zalo>                       ' + _('đưa dữ liệu Zalo về chỗ cũ'));  {noi18n}
  WriteLn('  --ai | --ai-dups | --ai-dedup --yes                ' + _('kho model AI · tìm model trùng · gộp bằng hard link (PRO)'));  {noi18n}
  WriteLn('  --outdated | --upgrade <Id>                        ' + _('phần mềm có bản mới (winget / apt / Homebrew) · cập nhật một gói'));  {noi18n}
  WriteLn('  --schedule install|remove|status                   ' + _('lịch dọn tự động (PRO) theo Cài đặt'));  {noi18n}
  WriteLn('  --rules-json | --update-rules                      ' + _('in bộ quy tắc đang dùng · tải bộ quy tắc mới'));  {noi18n}
  WriteLn;
  WriteLn(_('Trợ lý AI & liên kết:'));
  WriteLn('  --mcp | --mcp-config                               ' + _('máy chủ MCP (stdio) cho trợ lý AI · cấu hình mẫu'));  {noi18n}
  WriteLn('  --mcp-clients                                      ' + _('liệt kê trợ lý AI trên máy (Claude Desktop, Claude Code, Cursor, VS Code…) và trạng thái'));  {noi18n}
  WriteLn('  --mcp-install <tên|all> | --mcp-uninstall <tên|all> ' + _('tự thêm / gỡ tcleankit trong cấu hình trợ lý AI (sao lưu tệp cũ)'));  {noi18n}
  WriteLn('  --capabilities | --find-app tfa|tnk|tva|tck        ' + _('tKit Link: khả năng nhận · tìm app tinsoftware khác'));  {noi18n}
  WriteLn('  --explorer-menu on|off|status [--off <mã,…>]     ' + _('menu chuột phải của ổ đĩa / thư mục (Explorer, Nautilus, Dolphin, Nemo)'));  {noi18n}
  WriteLn('  --browser-status | --browser-install [chrome,edge,…] | --browser-uninstall [ds]');  {noi18n}
  WriteLn('                                                     ' + _('extension trình duyệt tKit tinsoftware: trạng thái · kết nối · gỡ kết nối'));  {noi18n}
  WriteLn;
  WriteLn(_('Bản quyền Pro (dùng thử 30 ngày; mã thoát 4 = tính năng PRO đang khoá):'));
  WriteLn('  --license | --machine-id | --activate <mã> | --deactivate');  {noi18n}
  WriteLn('  --lang vi|en  --version  --check-update');  {noi18n}
  WriteLn;
  WriteLn(_('Mã thoát: 0 xong · 1 lỗi · 2 sai cách dùng · 3 cần --yes · 4 PRO đang khoá.'));
  WriteLn(_(ScopeNote));
end;

function ModeArg: Integer;
var
  m: string;
begin
  m := LowerCase(OptVal('--mode'));
  if m = 'quarantine' then
    Result := CM_QUARANTINE
  else if m = 'recycle' then
    Result := CM_RECYCLE
  else if m = 'delete' then
    Result := CM_DELETE
  else if m = 'risk' then
    Result := CM_BY_RISK
  else
    Result := Store.Settings.CleanMode;
end;

function DoScan(OnlySafe: Boolean; out Ids: TStringArray): TRuleResults;
var
  sk: TStringList;
  s: string;
begin
  Ids := SplitIds(OptVal('--rules'));
  sk := TStringList.Create;
  try
    Result := ScanSync(PickRules(Ids, OnlySafe, sk));
    ApplySelection(Result, Ids);
    if not HasOpt('--json') then
      for s in sk do
        WriteLn(StdErr, _('Bỏ qua') + ' ' + s);
  finally
    sk.Free;
  end;
end;

function CmdScan: Integer;
var
  res: TRuleResults;
  ids: TStringArray;
  j: TJSONObject;
begin
  res := DoScan(HasOpt('--safe-only'), ids);
  try
    if HasOpt('--json') then
    begin
      j := ResultsJson(res);
      WriteLn(j.FormatJSON);
      j.Free;
    end
    else
      Write(ResultsText(res));
    Store.Settings.LastScanBytes := TotalBytes(res, True);
    Store.Settings.LastScanAt := Now;
    Store.Save;
  finally
    FreeResults(res);
  end;
  Result := 0;
end;

procedure PrintRun(const R: TRunInfo; Errors: TStrings);
var
  i: Integer;
begin
  WriteLn(Format(_('Đã dọn %s (%d tệp): giải phóng ngay %s · cách ly %s.'), [HumanBytes(R.Bytes), R.Files,
    HumanBytes(R.Freed), HumanBytes(R.Quarantined)]));
  if R.Quarantined > 0 then
    WriteLn(Format(_('Hoàn tác trong %d ngày: tCleanKit-cli --undo %s'), [Store.Settings.QuarantineDays, R.Id]));
  if R.Failed > 0 then
    WriteLn(Format(_('%d mục không dọn được (đang dùng / không có quyền) – xem nhật ký %s'), [R.Failed, R.Log]));
  for i := 0 to Min(9, Errors.Count - 1) do
    WriteLn('  ! ' + Errors[i]);
end;

function CmdClean(Auto: Boolean): Integer;
var
  res: TRuleResults;
  ids: TStringArray;
  job: TCleanJob;
  x: TRuleResult;
  mode, lim, pct: Integer;
begin
  if Auto then
  begin
    lim := StrToIntDef(OptVal('--if-free-below'), 0);
    pct := SystemFreePct;
    if (lim > 0) and (pct >= 0) and (pct >= lim) then
    begin
      WriteLn(Format(_('Ổ hệ thống còn trống %d%% (≥ %d%%) – lần này không cần dọn.'), [pct, lim]));
      Exit(0);
    end;
  end;
  mode := ModeArg;
  res := DoScan(Auto or HasOpt('--safe-only'), ids);
  try
    if TotalBytes(res, True) <= 0 then
    begin
      WriteLn(_('Máy đã sạch – không có gì để dọn trong các mục đã chọn.'));
      Exit(0);
    end;
    if not Auto and (HasOpt('--dry-run') or not HasOpt('--yes')) then
    begin
      Write(ResultsText(res));
      WriteLn;
      WriteLn(_('Sẽ làm:'));
      for x in res do
        if x.Selected and x.Available and (x.Rule.Kind <> rkReport) then
          WriteLn('  ' + x.Rule.Id + ': ' + ActionName(ActionFor(x.Rule, mode)));
      if HasOpt('--dry-run') then
        Exit(0);
      WriteLn;
      WriteLn(_('Chưa dọn. Thêm --yes để dọn thật.'));
      Exit(3);
    end;
    job := TCleanJob.Create(IfThen(Auto, 'auto', 'cli'));
    try
      job.Execute(res, mode);
      PrintRun(job.Run, job.Errors);
      if job.Run.Failed > 0 then
        Result := 1
      else
        Result := 0;
    finally
      job.Free;
    end;
    PurgeExpired;
  finally
    FreeResults(res);
  end;
end;

function CmdRules: Integer;
var
  i: Integer;
  r: TRule;

  function PadU(const S: string; W: Integer): string;
  begin
    Result := S;
    while Length(UTF8Decode(Result)) < W do
      Result := Result + ' ';
  end;

begin
  WriteLn(Format(_('Bộ quy tắc v%d (%s) – %s'), [RulesVersion, RulesDate, RulesSource]));
  for i in ApplicableIdx do
  begin
    r := Rules[i];
    WriteLn(PadU(IfThen(Store.RuleSelected(r.Id, r.DefaultOn), '* ', '  ') + r.Id, 24) + PadU(r.Group, 9) +
      PadU(RiskName(r.Risk), 12) + RuleName(r) + IfThen(r.Pro, ' [PRO]', '') + IfThen(r.Admin, ' [admin]', ''));  {noi18n}
  end;
  Result := 0;
end;

function CmdExplain: Integer;
var
  t: string;
  err: Boolean;
  o: TJSONObject;
begin
  o := TJSONObject.Create;
  try
    o.Add('id', OptVal('--explain'));
    // dùng chung nội dung với công cụ MCP explain_rule
    t := McpHandleLine('{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"explain_rule","arguments":' +
      o.AsJSON + '}}');   {noi18n}
  finally
    o.Free;
  end;
  with GetJSON(t) as TJSONObject do
    try
      err := Objects['result'].Get('isError', True);
      WriteLn(Objects['result'].Arrays['content'].Objects[0].Get('text', ''));
    finally
      Free;
    end;
  if err then
    Result := 1
  else
    Result := 0;
end;

function CmdPaths: Integer;
var
  k: Integer;
  p: string;
begin
  k := RuleIndex(OptVal('--paths'));
  if k < 0 then
  begin
    WriteLn(_('Không có quy tắc này.'));
    Exit(2);
  end;
  for p in RulePaths(Rules[k]) do
    WriteLn(p);
  Result := 0;
end;

function CmdHistory: Integer;
var
  i: Integer;
  r: TRunInfo;
begin
  Store.LoadRuns;
  if Length(Store.Runs) = 0 then
    WriteLn(_('Chưa có lần dọn nào.'));
  for i := High(Store.Runs) downto Max(0, High(Store.Runs) - 29) do
  begin
    r := Store.Runs[i];
    WriteLn(Format('%s  %s  %-5s  %10s  ' + _('cách ly') + ' %10s  %s', [r.Id, FormatDateTime('yyyy-mm-dd hh:nn', r.At),
      r.Source, HumanBytes(r.Bytes), HumanBytes(r.Quarantined), IfThen(r.Undone, _('đã hoàn tác'),
      IfThen(r.Purged, _('đã xả cách ly'), ''))]));
  end;
  WriteLn(Format(_('Tổng đã dọn từ trước tới nay: %s'), [HumanBytes(TotalFreed)]));
  Result := 0;
end;

function CmdReport: Integer;
var
  fn, err, id: string;
  runs: TRunArray;
  k: Integer;
  cl: Boolean;
begin
  Store.LoadRuns;
  fn := ExpandFileName(OptVal('--report'));
  if (fn = '') or (OptVal('--report') = '') then
  begin
    WriteLn(_('Thiếu tên tệp: --report <tệp.html|tệp.csv>'));
    Exit(1);
  end;
  id := OptVal('--run');
  if id <> '' then
  begin
    k := Store.RunIndex(id);
    if k < 0 then
    begin
      WriteLn(Format(_('Không thấy lần dọn %s.'), [id]));
      Exit(1);
    end;
    SetLength(runs, 1);
    runs[0] := Store.Runs[k];
  end
  else
    runs := Copy(Store.Runs);
  cl := HasOpt('--clean-report');
  if cl and not ProAllowed(pfCleanReport) then
    WriteLn(ProLockedMsg(pfCleanReport));
  if not WriteCleanReport(runs, fn, ReportFmtOf(fn), cl, OptVal('--org', Store.Settings.ReportOrg), err) then
  begin
    WriteLn(err);
    Exit(1);
  end;
  WriteLn(Format(_('Đã lưu báo cáo: %s'), [fn]));
  Result := 0;
end;

function CmdUndo: Integer;
var
  ok, fail: Integer;
begin
  UndoRun(OptVal('--undo'), ok, fail);
  if QuarBusy then
  begin
    WriteLn(_('Kho cách ly đang được tiến trình khác dùng (dọn tự động / dòng lệnh) – thử lại sau ít phút.'));
    Exit(1);
  end;
  if ok + fail = 0 then
  begin
    WriteLn(_('Lần dọn này không có tệp nào đang cách ly (tệp xoá hẳn / lệnh dọn không hoàn tác được).'));
    Exit(1);
  end;
  WriteLn(Format(_('Đã trả lại %d tệp, %d tệp không trả được (đã có tệp mới cùng tên).'), [ok, fail]));
  Result := IfThen(fail = 0, 0, 1);
end;

{ --restore <chuỗi trong đường dẫn> [--to <thư mục>] [--yes]: liệt kê tệp đã dọn khớp; --yes trả các tệp đang cách ly }
function CmdRestore: Integer;
var
  it: TCleanedItems;
  tr: Boolean;
  i, ok, sk, fl: Integer;
  idx: array of Integer;
  q: string;
begin
  q := OptVal('--restore');
  if StartsStr('-', q) then
    q := '';
  // trả mọi tệp đang cách ly của mọi lần dọn phải nói rõ --all (gõ nhầm "--restore --yes" không trả cả kho)
  if (Trim(q) = '') and HasOpt('--yes') and not HasOpt('--all') then
  begin
    WriteLn(_('Ghi tên tệp / thư mục cần trả (VD --restore bao-cao.docx), hoặc thêm --all để trả mọi tệp đang cách ly.'));
    Exit(2);
  end;
  it := ListCleaned(q, 5000, tr);
  if tr then
    WriteLn(_('Chỉ hiện 5000 tệp đầu – gõ tên để thu hẹp.'));
  idx := nil;
  for i := 0 to High(it) do
  begin
    WriteLn(Format('%-30s %10s  %s', [CleanedStateName(it[i].State), HumanBytes(it[i].Size), it[i].Path]));   {noi18n}
    if it[i].State = csQuarantine then
    begin
      SetLength(idx, Length(idx) + 1);
      idx[High(idx)] := i;
    end;
  end;
  if Length(idx) = 0 then
  begin
    WriteLn(_('Không có tệp đang cách ly nào khớp để trả lại.'));
    Exit(1);
  end;
  if not HasOpt('--yes') then
  begin
    WriteLn(Format(_('Thêm --yes để trả %d tệp đang cách ly.'), [Length(idx)]));
    Exit(3);
  end;
  RestoreItems(it, idx, OptVal('--to'), rcKeepBoth, ok, sk, fl);
  if QuarBusy then
  begin
    WriteLn(_('Kho cách ly đang được tiến trình khác dùng (dọn tự động / dòng lệnh) – thử lại sau ít phút.'));
    Exit(1);
  end;
  AuditLog('restore-files', Format('cli: %d ok, %d failed', [ok, fl]));   {noi18n}
  WriteLn(Format(_('Đã khôi phục %d tệp.'), [ok]) + IfThen(fl > 0, ' ' +
    Format(_('%d tệp không trả được (thiếu quyền / đường dẫn không còn).'), [fl]), ''));
  Result := IfThen(fl = 0, 0, 1);
end;

function CmdPurge: Integer;
var
  v: string;
  b: Int64;
begin
  v := OptVal('--purge', 'expired');
  if StartsStr('-', v) then
    v := 'expired';
  if v = 'expired' then
    b := PurgeExpired
  else
    b := PurgeRun(v);
  WriteLn(Format(_('Đã xả cách ly, giải phóng %s.'), [HumanBytes(b)]));
  if QuarOffline > 0 then
    WriteLn(Format(_('%d lần dọn có tệp cách ly trên ổ đang không cắm / không truy cập được – giữ nguyên, lần xả sau làm tiếp.'), [QuarOffline]));
  Result := 0;
end;

function CmdZalo: Integer;
var
  z: TZaloInfo;
  p: TZaloPlace;
  a: TZaloAccount;
begin
  z := ZaloScan;
  if not z.Installed then
  begin
    WriteLn(_('Không thấy Zalo PC trên máy này.'));
    Exit(0);
  end;
  WriteLn(Format(_('Zalo PC – tổng %s%s'), [HumanBytes(z.Total), IfThen(z.Running, ' · ' + _('đang chạy'), '')]));
  for p in z.Places do
    WriteLn(Format('  %-38s %10s  %s%s', [ZaloPlaceName(p.Kind), HumanBytes(p.Bytes), p.Dir,
      IfThen(p.IsJunction, ' → ' + p.Target, '')]));
  if Length(z.Accounts) > 0 then
  begin
    WriteLn(_('Tài khoản đã đăng nhập trên máy:'));
    for a in z.Accounts do
      WriteLn(Format('  %-24s %10s  %s  %s  %s', [ZaloAccountLabel(a.Id), HumanBytes(a.Bytes),
        FormatDateTime('yyyy-mm-dd hh:nn', a.Changed), ZaloLastUse(a.Changed), string.Join(' · ', a.Dirs)]));   {noi18n}
  end;
  Result := 0;
end;

type
  TCliProg = class
    Last: QWord;
    procedure OnProg(const Cur: string; Done, Total: Int64);
  end;

procedure TCliProg.OnProg(const Cur: string; Done, Total: Int64);
begin
  if GetTickCount64 - Last < 1000 then
    Exit;
  Last := GetTickCount64;
  if Total > 0 then
    WriteLn(StdErr, Format('%3d%%  %s', [Round(Done * 100 / Total), HumanBytes(Done)]));
end;

function CmdMoveZalo(Back: Boolean): Integer;
var
  pr: TCliProg;
  err: string;
  ok: Boolean;
begin
  if not Back and (OptVal('--to') = '') then
  begin
    WriteLn(_('Cách dùng: --move-zalo <thư mục Zalo> --to <thư mục ổ khác>'));
    Exit(2);
  end;
  pr := TCliProg.Create;
  try
    if Back then
      ok := ZaloUnmove(OptVal('--unmove-zalo'), @pr.OnProg, err)
    else
      ok := ZaloMove(OptVal('--move-zalo'), OptVal('--to'), @pr.OnProg, err);
  finally
    pr.Free;
  end;
  if ok then
  begin
    WriteLn(_('Xong. Mở lại Zalo và kiểm tra tin nhắn, ảnh cũ.'));
    Result := 0;
  end
  else
  begin
    WriteLn(_('Lỗi:') + ' ' + err);
    Result := 1;
  end;
end;

function CmdApps: Integer;
var
  u: TAppUse;
  min: Int64;
  us: TAppUses;
begin
  min := Int64(StrToIntDef(OptVal('--min'), 300)) * 1024 * 1024;
  us := AppSizeScan(min, nil, nil);
  MarkOrphans(us, ORPHAN_DAYS);
  for u in us do
  begin
    WriteLn(Format('%-26s %-22s %10s  %s', [u.Name, IfThen(u.Orphan, _('Có thể mồ côi'), IfThen(u.Def < 0, _('Tự phát hiện'), AppKindName(u.Kind))),
      HumanBytes(u.Bytes) + IfThen(u.Denied > 0, '+', ''), string.Join(' · ', u.Dirs)]));   {noi18n}
    if u.Tip <> '' then
      WriteLn('    ' + u.Tip);
  end;
  Result := 0;
end;

{ --explorer-menu on|off|status [--off <mã,…>] – menu chuột phải của trình quản lý tệp (IT triển khai hàng loạt) }
function CmdExplorerMenu: Integer;
var
  v, off: string;
  it: TXMenuItemArray;
  i: Integer;
begin
  Result := 0;
  v := LowerCase(OptVal('--explorer-menu'));   {noi18n}
  off := OptVal('--off', Store.Settings.XMenuOff);   {noi18n}
  if not XMenuSupported then
  begin
    WriteLn(_('Menu chuột phải chưa hỗ trợ hệ điều hành này.'));
    Exit(1);
  end;
  if v = 'on' then   {noi18n}
  begin
    if not XMenuInstall(off) then
    begin
      WriteLn(_('Không ghi được menu chuột phải.'));
      Exit(1);
    end;
    Store.Lock;
    Store.Settings.XMenuOff := off;
    Store.Unlock;
    Store.Save;
    WriteLn(Format(_('Đã thêm %s vào menu chuột phải.'), [XMenuTitle]));
  end
  else if v = 'off' then   {noi18n}
  begin
    XMenuRemove;
    WriteLn(_('Đã gỡ menu chuột phải.'));
  end
  else
  begin
    WriteLn(XMenuTitle + ': ' + IfThen(XMenuInstalled, _('đã thêm'), _('chưa thêm')));
    it := XMenuItems;
    for i := 0 to High(it) do
      WriteLn(Format('  %-10s %s%s', [it[i].Key, it[i].Caption,
        IfThen(Pos(',' + it[i].Key + ',', ',' + off + ',') > 0, '  [' + _('tắt') + ']', '')]));   {noi18n}
  end;
end;

function CmdClipboard: Integer;
var
  i: TClipInfo;
  h: THistState;
begin
  i := ClipInspect;
  WriteLn(_('Bảng tạm:') + ' ' + ClipSummary(i));
  if i.Busy then
  begin
    WriteLn(IfThen(i.Holder <> '', Format(_('Bảng tạm đang bị giữ bởi: %s'), [i.Holder]), _('Bảng tạm đang bị giữ (không rõ ứng dụng)')));
    WriteLn('  ' + ClipHolderTip(i.HolderKey));
    Result := 3;
  end
  else
  begin
    WriteLn(_('Bảng tạm hoạt động bình thường – không ứng dụng nào đang giữ.'));
    Result := 0;
  end;
  h := ClipHistory;
  if h.Supported then
    WriteLn(IfThen(h.Enabled, _('Lịch sử bảng tạm: đang bật'), _('Lịch sử bảng tạm: đang tắt')) + ' · ' +
      IfThen(h.Cloud, _('đồng bộ giữa các thiết bị: đang bật'), _('đồng bộ giữa các thiết bị: đang tắt')));
end;

function CmdRunning: Integer;
var
  a: TRunApps;
  r: TRunApp;
  mt, ma: Int64;
  why: string;
  n: Integer;
begin
  WriteLn(_('Thời gian hoạt động:') + ' ' + UptimeText(SysUptime) + IfThen(RebootPending(why),
    '  (' + Format(_('có bản cập nhật đang chờ khởi động lại: %s'), [why]) + ')', ''));   {noi18n}
  if MemInfo(mt, ma) and (mt > 0) then
    WriteLn(Format(_('RAM: đang dùng %s / %s (%d%%)'), [HumanBytes(mt - ma), HumanBytes(mt), Round((mt - ma) * 100 / mt)]));
  a := ListRunning(1000);
  AdviseRunning(a);
  n := 0;
  for r in a do
  begin
    if not HasOpt('--all') and (r.Critical or not r.Own) then
      Continue;
    WriteLn(Format('%-30s %10s %6.1f%% %4d  %s', [r.Name, HumanBytes(r.Mem), r.Cpu, Length(r.Pids), r.Tip]));   {noi18n}
    Inc(n);
    if n >= 40 then
      Break;
  end;
  Result := 0;
end;

function CmdProjects: Integer;
var
  root: string;
  pr: TProjects;
  i, j: Integer;
  tot, stale: Int64;
  rules: TDevRules;
begin
  root := OptVal('--projects');
  if (root = '') or not DirectoryExists(root) then
  begin
    WriteLn(StdErr, _('Cần thư mục: --projects <thư mục>'));
    Exit(1);
  end;
  pr := ProjScan(root, StrToIntDef(OptVal('--days'), 0), nil, nil);
  rules := DevRules;
  tot := 0;
  stale := 0;
  for i := 0 to High(pr) do
  begin
    WriteLn(Format('%s%-50s %10s  %s  %s', [IfThen(pr[i].Stale, '* ', '  '), pr[i].Root, HumanBytes(pr[i].Bytes),   {noi18n}
      IfThen(pr[i].Last > 0, FormatDateTime('yyyy-mm-dd', pr[i].Last), '–'), pr[i].Types]));   {noi18n}
    for j := 0 to High(pr[i].Arts) do
      WriteLn(Format('      %-44s %10s  %s', [ExtractFileName(pr[i].Arts[j].Path), HumanBytes(pr[i].Arts[j].Bytes),   {noi18n}
        DevRuleName(rules[pr[i].Arts[j].Rule])]));
    Inc(tot, pr[i].Bytes);
    if pr[i].Stale then
      Inc(stale, pr[i].Bytes);
  end;
  WriteLn(Format(_('%d dự án · thư mục dựng lại được %s · trong dự án ít dùng (*) %s. Dọn: thẻ AI & Lập trình › Dự án ít dùng.'),
    [Length(pr), HumanBytes(tot), HumanBytes(stale)]));
  Result := 0;
end;

function CmdUpgradeReady: Integer;
const
  MARK: array[TReadyState] of string = ('[OK]  ', '[!]   ', '[X]   ', '[i]   ');   {noi18n}
var
  c: TReadyCheck;
  bad: Integer;
begin
  bad := 0;
  for c in UpgradeReadyChecks(EnsureRange(StrToIntDef(OptVal('--need'), 20), 5, 200)) do
  begin
    WriteLn(MARK[c.State] + c.Title + IfThen(c.Bytes >= 0, ' – ' + HumanBytes(c.Bytes), ''));   {noi18n}
    WriteLn('      ' + c.Detail);   {noi18n}
    if c.Rules <> '' then
      WriteLn('      ' + Format(_('Dọn: %s'), ['tCleanKit-cli --clean --rules ' + c.Rules]));   {noi18n}
    if c.State in [rsWarn, rsFail] then
      Inc(bad);
  end;
  if bad = 0 then
    WriteLn(_('Máy sẵn sàng cho bản cập nhật lớn.'))
  else
    WriteLn(Format(_('%d mục nên xử lý trước khi cập nhật.'), [bad]));
  Result := IfThen(bad = 0, 0, 3);
end;

function CmdForecast: Integer;
var
  f: TDriveForecast;
  m: string;
begin
  ForecastRecord;
  for f in ForecastAll do
  begin
    Write(Format('%-24s %10s / %-10s  ', [f.Drive, HumanBytes(f.Free), HumanBytes(f.Total)]));   {noi18n}
    if f.DaysLeft >= 0 then
      WriteLn(Format(_('giảm %s/ngày · đầy sau khoảng %d ngày (%d ngày số liệu)'), [HumanBytes(Round(Abs(f.SlopePerDay))), f.DaysLeft, f.Samples]))
    else if f.Samples < 5 then
      WriteLn(Format(_('chưa đủ số liệu (%d ngày, cần 5)'), [f.Samples]))
    else
      WriteLn(Format(_('không đầy thêm (%d ngày số liệu)'), [f.Samples]));
  end;
  if ForecastWarning(m) then
  begin
    WriteLn(m);
    Exit(3);
  end;
  Result := 0;
end;

function CmdSdks: Integer;
var
  x: TSdkItem;
  st: string;
  sug: Int64;
  n: Integer;
begin
  sug := 0;
  n := 0;
  for x in ListSdks(nil) do
  begin
    if HasOpt('--suggested') and not x.Suggest then
      Continue;
    if x.Current then
      st := _('đang dùng')
    else if x.Suggest then
      st := _('nên gỡ')
    else
      st := '';
    WriteLn(Format('%-18s %-30s %10s  %s', [x.Name, x.Version, IfThen(x.Bytes >= 0, HumanBytes(x.Bytes), '–'), st]));   {noi18n}
    WriteLn('      ' + x.Path);   {noi18n}
    if x.RemoveCmd <> '' then
      WriteLn('      ' + x.RemoveCmd);   {noi18n}
    if x.Note <> '' then
      WriteLn('      ' + x.Note);   {noi18n}
    if x.Suggest then
    begin
      Inc(n);
      if x.Bytes > 0 then
        Inc(sug, x.Bytes);
    end;
  end;
  WriteLn(Format(_('%d bản nên gỡ (%s). Gỡ bằng lệnh chính thức ở trên, hoặc thẻ AI & Lập trình › Runtime & SDK.'), [n, HumanBytes(sug)]));
  Result := 0;
end;

function CmdUsbJunk: Integer;
var
  roots: TStringArray;
  root: string;
  res: TRuleResult;
  job: TCleanJob;
  i: Integer;
  tot: Int64;
  nf: Integer;
begin
  root := OptVal('--usb-junk');
  if root <> '' then
  begin
    if not DirectoryExists(root) then
    begin
      WriteLn(StdErr, Format(_('Không thấy thư mục: %s'), [root]));
      Exit(1);
    end;
    roots := [root];
  end
  else
    roots := RemovableRoots;
  if Length(roots) = 0 then
  begin
    WriteLn(_('Không thấy USB / thẻ nhớ nào – cắm vào hoặc chỉ rõ: --usb-junk <ổ / thư mục>'));
    Exit(0);
  end;
  Result := 0;
  for root in roots do
  begin
    res := UsbJunkScan(root, nil);
    try
      tot := res.Bytes;
      nf := res.Files.Count;
      WriteLn(Format(_('%s: %d tệp ẩn hệ thống (%s)'), [root, nf, HumanBytes(tot)]));
      if not HasOpt('--clean') then
      begin
        for i := 0 to Min(nf, 30) - 1 do
          WriteLn('  ' + res.Files[i]);   {noi18n}
        if nf > 30 then
          WriteLn('  …');   {noi18n}
        Continue;
      end;
      if nf = 0 then
        Continue;
      if not HasOpt('--yes') then
      begin
        WriteLn(_('Thêm --yes để dọn.'));
        Result := 2;
        Continue;
      end;
      res.Selected := True;
      job := TCleanJob.Create('cli');   {noi18n}
      try
        job.Execute([res]);
        WriteLn(Format(_('Đã dọn %d tệp ẩn (%s).'), [job.Run.Files, HumanBytes(job.Run.Bytes)]));
      finally
        job.Free;
      end;
    finally
      res.Free;
    end;
  end;
end;

function CmdPolicy: Integer;
begin
  if SameText(OptVal('--policy'), 'template') then   {noi18n}
    WriteLn(PolicyTemplate)
  else
    WriteLn(PolicySummary);
  Result := IfThen(Policy.Err <> '', 1, 0);
end;

function CmdExtensions: Integer;
var
  l: TBrowserExts;
  e: TBrowserExt;
  j: TExtJunks;
  x: TExtJunk;
  sel: array of Boolean;
  res: TRuleResult;
  job: TCleanJob;
  i, rev: Integer;
  tot: Int64;
begin
  rev := 0;
  if not HasOpt('--junk') and not HasOpt('--clean-junk') then
  begin
    l := ListBrowserExts(nil);
    for e in l do
    begin
      WriteLn(Format('%-16s %-14s %-32s %-10s %s', [ExtBrowserName(e.Browser), e.Profile, e.Name, e.Version,   {noi18n}
        IfThen(e.Enabled, _('đang bật'), _('đã tắt'))]));
      if e.Flags - [efDisabled, efDefault] <> [] then
        WriteLn('      ' + _('Nên xem lại:') + ' ' + ExtFlagText(e.Flags - [efDisabled, efDefault]));   {noi18n}
      if e.Perms <> '' then
        WriteLn('      ' + e.Perms);   {noi18n}
      if e.PolicySource <> '' then
        WriteLn('      ' + e.PolicySource);   {noi18n}
      if e.Flags * [efNotStore, efPolicy, efBroadHosts, efRiskyPerms] <> [] then
        Inc(rev);
    end;
    WriteLn(Format(_('%d tiện ích, %d nên xem lại – gỡ trong trang tiện ích của trình duyệt.'), [Length(l), rev]));
  end;
  j := FindExtJunk(nil);
  tot := 0;
  for x in j do
  begin
    if HasOpt('--junk') or HasOpt('--clean-junk') then
      WriteLn(Format('%-16s %-12s %10s  %s', [ExtBrowserName(x.Browser), x.Kind, HumanBytes(x.Bytes), x.Path]));   {noi18n}
    Inc(tot, x.Bytes);
  end;
  WriteLn(Format(_('Dữ liệu thừa của tiện ích: %d mục, %s.'), [Length(j), HumanBytes(tot)]));
  Result := 0;
  if not HasOpt('--clean-junk') or (Length(j) = 0) then
    Exit;
  if not HasOpt('--yes') then
  begin
    WriteLn(_('Thêm --yes để dọn.'));
    Exit(2);
  end;
  SetLength(sel, Length(j));
  for i := 0 to High(sel) do
    sel[i] := True;
  res := ExtJunkToResult(j, sel);
  try
    if res.Running <> '' then
      WriteLn(Format(_('Bỏ qua dữ liệu của trình duyệt đang mở: %s'), [res.Running]));
    res.Selected := True;
    job := TCleanJob.Create('cli');   {noi18n}
    try
      job.Execute([res], CM_QUARANTINE);
      WriteLn(Format(_('Đã chuyển %s (%d tệp) vào cách ly – hoàn tác: --undo %s'), [HumanBytes(job.Run.Quarantined), job.Run.Files, job.Run.Id]));
    finally
      job.Free;
    end;
  finally
    res.Free;
  end;
end;

function CmdBrowserCheck: Integer;
var
  h: THijackItem;
  rev: Integer;
begin
  rev := 0;
  for h in HijackScan(nil) do
  begin
    WriteLn(IfThen(h.Sev = hsReview, '[!] ', '[i] ') + h.Title + IfThen(h.Browser <> '', ' – ' + h.Browser +   {noi18n}
      IfThen(h.Profile <> '', ' · ' + h.Profile, ''), ''));   {noi18n}
    if h.Value <> '' then
      WriteLn('    ' + h.Value);   {noi18n}
    if h.Where <> '' then
      WriteLn('    ' + h.Where);   {noi18n}
    WriteLn('    ' + h.Advice);   {noi18n}
    if h.Sev = hsReview then
      Inc(rev);
  end;
  if rev = 0 then
    WriteLn(_('Không thấy gì khác thường.'))
  else
    WriteLn(Format(_('%d mục nên xem lại.'), [rev]));
  Result := IfThen(rev = 0, 0, 3);
end;

procedure PrintAvStatus(const A: TAvStatus);
begin
  if A.Engine = aeNone then
  begin
    WriteLn(IfThen(A.Err <> '', A.Err, _('Chưa có công cụ bảo vệ nào quét được.')));
    Exit;
  end;
  WriteLn(A.Name);
  if A.Engine in [aeDefender, aeThirdParty] then
    WriteLn('  ' + IfThen(A.RealTime, _('bảo vệ thời gian thực: bật'), _('bảo vệ thời gian thực: TẮT')) + ' · ' +   {noi18n}
      IfThen(A.PuaOn, _('chặn PUA: bật'), _('chặn PUA: tắt')));
  if A.SigVersion <> '' then
    WriteLn('  ' + Format(_('định nghĩa %s'), [A.SigVersion]) + IfThen(A.SigAge >= 0, ' (' + Format(_('%d ngày trước'), [A.SigAge]) + ')', ''));   {noi18n}
  if A.LastQuick > 0 then
    WriteLn('  ' + Format(_('quét nhanh gần nhất %s'), [FormatDateTime('yyyy-mm-dd', A.LastQuick)]));   {noi18n}
  if A.Others <> '' then
    WriteLn('  ' + Format(_('đang dùng: %s'), [A.Others]));   {noi18n}
end;

function CmdMalware: Integer;
var
  t: TAvThreat;
  x: TSuspect;
  th: TAvThreats;
  su: TSuspects;
begin
  PrintAvStatus(AvStatus);
  th := AvThreats(90);
  if Length(th) > 0 then
  begin
    WriteLn(_('Phát hiện trong 90 ngày:'));
    for t in th do
      WriteLn(Format('  %s  %-36s %-12s %-14s %s', [IfThen(t.When > 0, FormatDateTime('yyyy-mm-dd', t.When), '–'), t.Name, t.Severity, t.Status, t.Path]));   {noi18n}
  end;
  su := StartupSuspects;
  if Length(su) > 0 then
  begin
    WriteLn(_('Mục khởi động cùng máy nên xem lại:'));
    for x in su do
      WriteLn(Format('  %-24s %s'#10'      %s', [x.Name, x.Why, x.Command]));   {noi18n}
  end;
  Result := IfThen(Length(su) > 0, 3, 0);
end;

function CmdMalwareScan: Integer;
var
  v, lg, err: string;
  k: TAvScanKind;
  f: Integer;
begin
  v := OptVal('--malware-scan');
  if SameText(v, 'quick') or (v = '') then   {noi18n}
    k := askQuick
  else if SameText(v, 'full') then   {noi18n}
    k := askFull
  else
    k := askCustom;
  WriteLn(_('Đang quét bằng công cụ bảo vệ có sẵn…'));
  if not AvScan(k, IfThen(k = askCustom, v, ''), nil, f, lg, err) then
  begin
    WriteLn(StdErr, err);
    Exit(1);
  end;
  if f > 0 then
  begin
    WriteLn(Format(_('Công cụ bảo vệ phát hiện %d mục.'), [f]));
    WriteLn(lg);
    Exit(3);
  end;
  WriteLn(_('Quét xong – không phát hiện gì.'));
  Result := 0;
end;

function CmdMalwareUpdate: Integer;
var
  err: string;
begin
  if AvUpdateSignatures(err) then
  begin
    WriteLn(_('Đã cập nhật định nghĩa.'));
    Result := 0;
  end
  else
  begin
    WriteLn(StdErr, err);
    Result := 1;
  end;
end;

function CmdInstalled: Integer;
var
  l: TInstalledApps;
  a: TInstalledApp;
  tot: Int64;
  n: Integer;
begin
  l := ListInstalled(False, nil);
  tot := 0;
  n := 0;
  for a in l do
  begin
    if not a.IsApp and not HasOpt('--all') then
      Continue;
    WriteLn(Format('%-44s %-16s %10s  %s', [Copy(a.Name, 1, 44), Copy(a.Version, 1, 16),
      IfThen(a.Bytes > 0, HumanBytes(a.Bytes), '–'), a.Publisher]));   {noi18n}
    if a.Bytes > 0 then
    begin
      Inc(tot, a.Bytes);
      Inc(n);
    end;
  end;
  WriteLn(Format(_('Tổng dung lượng cài đặt: %s (%d phần mềm có khai báo dung lượng)'), [HumanBytes(tot), n]));
  Result := 0;
end;

function CmdSysApps: Integer;
var
  l: TSysApps;
  a: TSysApp;
  err: string;
begin
  Result := 0;
  if OptVal('--name') <> '' then
  begin
    a := Default(TSysApp);
    a.PkgName := OptVal('--name');
    ClassifySysApp(a, SysAppCatalog);
    WriteLn(a.PkgName + ' → ' + a.Name);   {noi18n}
    WriteLn(SysLevelName(a.Level) + ': ' + a.Why);   {noi18n}
    Exit;
  end;
  if not SysAppsSupported then
  begin
    WriteLn(_('Danh sách ứng dụng cài sẵn chỉ có trên Windows 10 / 11. Trên Linux / macOS, ứng dụng cài sẵn là gói của hệ điều hành – gỡ bằng trình quản lý gói có thể làm hỏng môi trường máy tính.'));
    Exit;
  end;
  l := ListSysApps(True, nil, err);
  if err <> '' then
  begin
    WriteLn(_('Lỗi:') + ' ' + err);
    Exit(1);
  end;
  for a in l do
  begin
    if (a.Level in [slKeep, slOther]) and not HasOpt('--all') then
      Continue;
    WriteLn(Format('%-12s %10s  %-36s %s', [SysLevelName(a.Level), IfThen(a.Bytes > 0, HumanBytes(a.Bytes), '–'),
      Copy(a.Name, 1, 36), a.PkgName]));   {noi18n}
    WriteLn('    ' + a.Why);   {noi18n}
  end;
  WriteLn(_('Gỡ trong giao diện: thẻ Phần mềm › Ứng dụng cài sẵn (chỉ tài khoản hiện tại, cài lại được từ Microsoft Store).'));
end;

function CmdStartupApps: Integer;
var
  l: TStartupItems;
  it: TStartupItem;
begin
  l := ListStartup;
  for it in l do
    WriteLn(Format('%-6s %-32s %-28s %s', [IfThen(it.Enabled, _('bật'), _('tắt')), Copy(it.Name, 1, 32),
      Copy(it.Where, 1, 28), it.Command]));   {noi18n}
  WriteLn(Format(_('%d mục. Chỉ xem – bật / tắt trong cài đặt của hệ điều hành.'), [Length(l)]));
  Result := 0;
end;

function CmdLeftovers: Integer;
var
  app: TInstalledApp;
  inst: TInstalledApps;
  i: Integer;
  lo: TLeftovers;
  sel: array of Boolean;
  res: TRuleResult;
  job: TCleanJob;
  any: Boolean;
begin
  app := Default(TInstalledApp);
  app.Name := OptVal('--leftovers');
  app.Publisher := OptVal('--publisher');
  if NormAppName(app.Name) = '' then
  begin
    WriteLn(_('Cách dùng: --leftovers "<tên phần mềm đã gỡ>" [--publisher <nhà phát hành>] [--yes]'));
    Exit(2);
  end;
  inst := ListInstalled(False, nil);
  for i := 0 to High(inst) do
    if NormAppName(inst[i].Name) = NormAppName(app.Name) then
    begin
      WriteLn(Format(_('%s vẫn đang cài – gỡ trước rồi mới tìm tệp còn sót.'), [inst[i].Name]));
      Exit(1);
    end;
  lo := FindLeftovers(app, inst);
  if Length(lo) = 0 then
  begin
    WriteLn(_('Không thấy tệp còn sót.'));
    Exit(0);
  end;
  SetLength(sel, Length(lo));
  any := False;
  for i := 0 to High(lo) do
  begin
    sel[i] := lo[i].Kind <> lkRegistry;
    any := any or sel[i];
    WriteLn(Format('%10s  %s', [IfThen(lo[i].Kind = lkRegistry, '–', HumanBytes(lo[i].Bytes)), lo[i].Path]));   {noi18n}
    WriteLn('            ' + lo[i].Why);
  end;
  if not any then
    Exit(0);
  if not HasOpt('--yes') then
  begin
    WriteLn(_('Thêm --yes để dọn (vào cách ly, hoàn tác được bằng --undo).'));
    Exit(3);
  end;
  res := LeftoversToResult(lo, sel);
  job := TCleanJob.Create('cli');
  try
    job.Execute([res], CM_QUARANTINE);
    WriteLn(Format(_('Đã cách ly %d tệp, %s · mã lần dọn %s'), [job.Run.Files, HumanBytes(job.Run.Quarantined), job.Run.Id]));
    Result := IfThen(job.Run.Failed > 0, 1, 0);
  finally
    job.Free;
    res.Free;
  end;
end;

function CmdRelocate: Integer;
var
  st: TRelocStates;
  r: TRelocState;
begin
  st := RelocScan;
  if Length(st) = 0 then
    WriteLn(_('Không thấy dữ liệu ứng dụng nào trong danh mục trên máy này.'));
  for r in st do
  begin
    WriteLn(Format('%-12s %-24s %10s  %s', [r.Item.Id, r.Item.App, HumanBytes(r.Bytes),
      IfThen(r.Linked, r.Dir + ' → ' + r.Target, r.Dir)]));
    if r.Item.Official <> '' then
      WriteLn('             ' + _('Cách chính thức:') + ' ' + r.Item.Official);
    if r.Running <> '' then
      WriteLn('             ' + Format(_('đóng %s trước'), [r.Running]));
  end;
  Result := 0;
end;

function CmdRelMove(Back: Boolean): Integer;
var
  st: TRelocStates;
  r: TRelocState;
  id, dst, err: string;
  pr: TCliProg;
  ok, found: Boolean;
begin
  id := OptVal(IfThen(Back, '--move-back', '--move'));
  if (id = '') or (not Back and (OptVal('--to') = '')) then
  begin
    WriteLn(_('Cách dùng: --move <mã> --to <thư mục ổ khác> --yes · --move-back <mã> --yes (mã: xem --relocate)'));
    Exit(2);
  end;
  st := RelocScan;
  found := False;
  for r in st do
    if SameText(r.Item.Id, id) then
    begin
      found := True;
      Break;
    end;
  if not found then
  begin
    WriteLn(Format(_('Không thấy mục "%s" trên máy này – xem --relocate.'), [id]));
    Exit(2);
  end;
  if Back then
    dst := r.Target
  else
    dst := RelocDest(r.Item, r.Dir, OptVal('--to'));
  if not HasOpt('--yes') then
  begin
    if Back then
      WriteLn(Format(_('Sẽ chép %s về %s rồi bỏ liên kết.'), [r.Target, r.Dir]))
    else
      WriteLn(Format(_('Sẽ chuyển %s (%s) sang %s và đặt liên kết thư mục ở chỗ cũ.'), [r.Dir, HumanBytes(r.Bytes), dst]));
    if (not Back) and (r.Item.Official <> '') then
      WriteLn(_('Cách chính thức:') + ' ' + r.Item.Official);
    WriteLn(_('Thêm --yes để thực hiện.'));
    Exit(3);
  end;
  pr := TCliProg.Create;
  try
    if Back then
      ok := RelocBack(r.Dir, r.Item.Procs, r.Item.App, 'moves.tsv', @pr.OnProg, err)   {noi18n}
    else
      ok := RelocMove(r.Dir, dst, r.Item.Procs, r.Item.App, 'moves.tsv', @pr.OnProg, err);   {noi18n}
  finally
    pr.Free;
  end;
  if ok then
  begin
    WriteLn(Format(_('Xong. Mở lại %s và kiểm tra dữ liệu.'), [r.Item.App]));
    Result := 0;
  end
  else
  begin
    WriteLn(_('Lỗi:') + ' ' + err);
    Result := 1;
  end;
end;

{ Mode: 0 đo · 1 nén · 2 giải nén }
function CmdCompact(Mode: Integer): Integer;
var
  dir, why: string;
  st: TCompactStats;
  pr: TCliProg;
  algo: TCompactAlgo;
begin
  case Mode of
    0: dir := OptVal('--compact-info');
    1: dir := OptVal('--compact');
  else
    dir := OptVal('--uncompact');
  end;
  if dir = '' then
  begin
    WriteLn(_('Cách dùng: --compact <thư mục> [--algo xpress8k] --yes · --uncompact <thư mục> --yes · --compact-info <thư mục>'));
    Exit(2);
  end;
  why := CompactRefuse(dir);
  if (why <> '') and (Mode <> 2) then
  begin
    WriteLn(why);
    Exit(1);
  end;
  algo := CompactAlgoOf(OptVal('--algo', 'xpress8k'), caXpress8K);   {noi18n}
  if (Mode > 0) and not HasOpt('--yes') then
  begin
    if Mode = 1 then
      WriteLn(Format(_('Sẽ nén %s bằng %s.'), [dir, CompactAlgoName(algo)]))
    else
      WriteLn(Format(_('Sẽ giải nén các tệp đã nén trong %s.'), [dir]));
    WriteLn(_('Thêm --yes để thực hiện.'));
    Exit(3);
  end;
  pr := TCliProg.Create;
  try
    case Mode of
      0: st := CompactMeasure(dir, nil);
      1: st := CompactDir(dir, algo, @pr.OnProg, nil);
    else
      st := UncompactDir(dir, @pr.OnProg, nil);
    end;
  finally
    pr.Free;
  end;
  WriteLn(Format(_('%d tệp · kích thước %s · trên ổ đĩa %s · %d tệp đang nén'), [st.Files, HumanBytes(st.Size),
    HumanBytes(st.OnDisk), st.Already + IfThen(Mode = 1, st.Done, 0)]));
  if Mode > 0 then
    WriteLn(Format(_('Đã xử lý %d tệp, bỏ qua %d.'), [st.Done, st.Skipped]));
  Result := 0;
end;

function CmdCompactOs: Integer;
var
  a, o: string;
  k: Integer;
begin
  a := LowerCase(OptVal('--compact-os', 'status'));   {noi18n}
  if (a = '') or (a[1] = '-') then
    a := 'status';   {noi18n}
  k := CompactOsState;
  if a = 'status' then   {noi18n}
  begin
    case k of
      1: WriteLn(_('Nén hệ điều hành (Compact OS): đang bật.'));
      0: WriteLn(_('Nén hệ điều hành (Compact OS): đang tắt.'));
    else
      WriteLn(_('Nén hệ điều hành (Compact OS): không rõ / không hỗ trợ trên máy này.'));
    end;
    Exit(0);
  end;
  if (a <> 'on') and (a <> 'off') then   {noi18n}
  begin
    WriteLn(_('Cách dùng: --compact-os [status|on|off] [--yes]'));
    Exit(2);
  end;
  if k < 0 then
  begin
    WriteLn(_('Nén hệ điều hành (Compact OS): không rõ / không hỗ trợ trên máy này.'));
    Exit(1);
  end;
  if not IsElevated then
  begin
    WriteLn(_('Cần quyền quản trị (Run as administrator).'));
    Exit(1);
  end;
  if not HasOpt('--yes') then
  begin
    WriteLn(IfThen(a = 'on', _('Sẽ bật nén hệ điều hành (compact /CompactOS:always), mất 10–30 phút.'),   {noi18n}
      _('Sẽ tắt nén hệ điều hành (compact /CompactOS:never), ổ C cần thêm khoảng 2 GB.')));
    WriteLn(_('Thêm --yes để thực hiện.'));
    Exit(3);
  end;
  if CompactOsSet(a = 'on', o) then   {noi18n}
    Result := 0
  else
    Result := 1;
  WriteLn(o);
end;

function CmdAi(Mode: Integer): Integer;
var
  st: TAiStores;
  s: TAiStore;
  files: TAiFiles;
  f: TAiFile;
  g: TDupGroup;
  dups: TDupGroups;
  cancel: Boolean;
  i: Integer;
  saved: Int64;
  err: string;
begin
  Result := 0;
  st := AiStores;
  for s in st do
    WriteLn(Format('%-14s %10s  %3d model  %s', [AiStoreName(s.Kind), HumanBytes(s.Bytes), s.Models, s.Dir]));  {noi18n}
  if Length(st) = 0 then
  begin
    WriteLn(_('Không thấy kho model AI nào (Ollama, Hugging Face, LM Studio, thư mục tự thêm).'));
    Exit;
  end;
  files := AiModelFiles(st);
  if Mode = 0 then
  begin
    for f in files do
      WriteLn(Format('  %10s  %-40s %s', [HumanBytes(f.Size), f.Name, f.Path]));
    Exit;
  end;
  if (Mode = 2) and not ProAllowed(pfAiDedup) then
  begin
    WriteLn(ProLockedMsg(pfAiDedup));
    Exit(4);
  end;
  cancel := False;
  dups := AiFindDuplicates(files, nil, cancel);
  if Length(dups) = 0 then
  begin
    WriteLn(_('Không có model trùng nhau.'));
    Exit;
  end;
  saved := 0;
  for g in dups do
  begin
    WriteLn(Format(_('Trùng %d bản × %s – lấy lại được %s'), [Length(g.Items), HumanBytes(g.Size),
      HumanBytes(g.Saving)]));
    for i in g.Items do
      WriteLn('    ' + files[i].Path);
    if Mode = 2 then
    begin
      if not HasOpt('--yes') then
        Continue;
      Inc(saved, AiDedupGroup(files, g, err));
      if err <> '' then
        WriteLn('    ! ' + err);
    end;
  end;
  if (Mode = 2) and not HasOpt('--yes') then
  begin
    WriteLn(_('Chưa gộp. Thêm --yes để gộp bằng hard link.'));
    Exit(3);
  end;
  if Mode = 2 then
    WriteLn(Format(_('Đã gộp, lấy lại %s.'), [HumanBytes(saved)]));
end;

function CmdOutdated: Integer;
var
  items: TOutdatedArray;
  it: TOutdated;
  err: string;
begin
  if not ListOutdated(items, err) then
  begin
    WriteLn(_('Lỗi:') + ' ' + err);
    Exit(1);
  end;
  if Length(items) = 0 then
    WriteLn(_('Mọi phần mềm đã là bản mới nhất.'));
  for it in items do
    WriteLn(Format('%-36s %-36s %-16s → %s', [Copy(it.Name, 1, 35), Copy(it.Id, 1, 35), it.Current, it.Available]));
  Result := 0;
end;

function CmdUpgrade: Integer;
var
  o: string;
begin
  if UpgradeOne(OptVal('--upgrade'), o) then
    Result := 0
  else
    Result := 1;
  WriteLn(Trim(o));
end;

function CmdSchedule: Integer;
var
  a, err: string;
begin
  a := LowerCase(OptVal('--schedule', 'status'));
  Result := 0;
  if a = 'install' then
  begin
    if not ProAllowed(pfSchedule) then
    begin
      WriteLn(ProLockedMsg(pfSchedule));
      Exit(4);
    end;
    if SchedInstall(err) then
    begin
      Store.Settings.SchedOn := True;
      Store.Save;
      WriteLn(_('Đã đặt lịch:') + ' ' + SchedDescribe);
    end
    else
    begin
      WriteLn(_('Lỗi:') + ' ' + err);
      Result := 1;
    end;
  end
  else if a = 'remove' then
  begin
    SchedRemove(err);
    Store.Settings.SchedOn := False;
    Store.Save;
    WriteLn(_('Đã gỡ lịch dọn tự động.'));
  end
  else if SchedInstalled then
    WriteLn(_('Đang bật:') + ' ' + SchedDescribe)
  else
    WriteLn(_('Chưa đặt lịch dọn tự động.'));
end;

function CmdLicense: Integer;
var
  lic: TLicense;
begin
  WriteLn(ProSettingsText);
  if CurrentLicense(lic) then
    WriteLn('  ' + lic.Org + ' · ' + PlanName(lic.Plan) + ' · ' + lic.Id);
  WriteLn(_('Mã máy:') + ' ' + MachineId + '  (' + MachineName + ')');
  WriteLn(_('Tính năng PRO:'));
  WriteLn(ProFeatList);
  Result := IfThen(ProUnlocked, 0, 2);
end;

function CmdActivate: Integer;
var
  v, err: string;
  lic: TLicense;
  ok: Boolean;
begin
  v := Trim(OptVal('--activate'));
  if v = '' then
  begin
    WriteLn(_('Cách dùng: --activate <mã ngắn TCK-XXXX-XXXX-XXXX-XXXX | mã dài TCK1-… | file.lic> (mã trọn bộ tKit: TKS-… / TKS1-…)'));
    Exit(2);
  end;
  if IsShortKey(v) then
    ok := ActivateOnline(v, lic, err)
  else
    ok := InstallLicense(v, lic, err);
  if not ok then
  begin
    WriteLn(_('Lỗi:') + ' ' + err);
    Exit(1);
  end;
  WriteLn(Format(_('Đã kích hoạt Pro cho %s. Cảm ơn bạn đã ủng hộ tinsoftware!'), [lic.Org]));
  Result := 0;
end;

function CmdUpdateRules: Integer;
var
  o, err, fn: string;
begin
  fn := DataDir + 'rules.json.new';
  if RunCapture(CurlExe, ['-fsSL', '--max-time', '30', '-o', fn, RulesUrl], o, 60000) <> 0 then
  begin
    WriteLn(_('Không tải được bộ quy tắc mới.') + ' ' + Trim(o));
    Exit(1);
  end;
  with TStringList.Create do
    try
      LoadFromFile(fn);
      if not LoadRulesJson(Text, err, False) then
      begin
        WriteLn(_('Bộ quy tắc tải về không hợp lệ:') + ' ' + err);
        DeleteFile(fn);
        Exit(1);
      end;
    finally
      Free;
    end;
  DeleteFile(DataDir + 'rules.json');
  RenameFile(fn, DataDir + 'rules.json');
  LoadRules;
  WriteLn(Format(_('Bộ quy tắc v%d (%s) – %s'), [RulesVersion, RulesDate, RulesSource]));
  Result := 0;
end;

{ --mcp-clients · --mcp-install <key|all> · --mcp-uninstall <key|all> (skill tkit-link mục 7a) }
function CmdMcpClients: Integer;
var
  v, msg, f, exe: string;
  i: Integer;
  st: TMcpClientState;
  remove, ok, any: Boolean;
begin
  Result := 0;
  if HasOpt('--mcp-clients') then
  begin
    for i := 0 to High(MCP_CLIENTS) do
    begin
      st := McpClientState(i);
      WriteLn(Format('%-16s %-20s %s', [MCP_CLIENTS[i].Key, MCP_CLIENTS[i].Name,   {noi18n}
        IfThen(st.Broken, _('cấu hình lỗi / đặt sai chỗ – chạy --mcp-install để sửa'), IfThen(st.Configured, _('đã thêm'),
        IfThen(st.Installed, _('có trên máy – chưa thêm'), _('không thấy trên máy'))))]));
      if st.Installed or st.Configured then
        for f in st.Files do
          WriteLn('                 ' + f);
    end;
    Exit(0);
  end;
  remove := HasOpt('--mcp-uninstall');
  if remove then
    v := OptVal('--mcp-uninstall')
  else
    v := OptVal('--mcp-install');
  exe := CliPath;
  if not FileExists(exe) then
    exe := ExpandFileName(ParamStr(0));
  any := False;
  for i := 0 to High(MCP_CLIENTS) do
  begin
    if SameText(v, 'all') then   {noi18n}
    begin
      st := McpClientState(i);
      if not (st.Installed or (remove and st.Configured)) then
        Continue;
    end
    else if not SameText(v, MCP_CLIENTS[i].Key) then
      Continue;
    any := True;
    if remove then
      ok := McpClientUninstall(i, msg)
    else
      ok := McpClientInstall(i, exe, [], msg);
    WriteLn(MCP_CLIENTS[i].Name + ': ' + IfThen(ok, IfThen(remove, _('đã gỡ'), _('đã thêm')), _('lỗi')));
    if msg <> '' then
      WriteLn('  ' + StringReplace(msg, LineEnding, LineEnding + '  ', [rfReplaceAll]));
    if not ok then
      Result := 1;
  end;
  if not any then
  begin
    WriteLn(_('Lỗi: cần tên trợ lý AI hoặc all – xem --mcp-clients'));
    Exit(2);
  end;
  if not remove then
    WriteLn(_('Thoát hẳn trợ lý AI (Claude Desktop: chuột phải biểu tượng ở khay hệ thống › Quit) rồi mở lại để nhận máy chủ MCP.'));
end;

{ extension trình duyệt tKit tinsoftware (skill tkit-link mục 7d): --browser-status · --browser-install [chrome,edge,…] ·
  --browser-uninstall [ds] – không ghi danh sách = mọi trình duyệt có trên máy }
function CmdBrowser: Integer;
var
  b: TKitBrowser;
  st: TKitBrowserState;
  lst, m, exe: string;
  ok: Boolean;
begin
  Result := 0;
  if HasOpt('--browser-install') then
    lst := LowerCase(OptVal('--browser-install'))
  else if HasOpt('--browser-uninstall') then
    lst := LowerCase(OptVal('--browser-uninstall'))
  else
    lst := '';
  if (lst <> '') and (lst[1] = '-') then
    lst := '';
  exe := CliPath;
  if not FileExists(exe) then
    exe := ExpandFileName(ParamStr(0));
  for b := Low(TKitBrowser) to High(TKitBrowser) do
  begin
    st := KitBrowserState('tck', b);   {noi18n}
    if HasOpt('--browser-status') then
    begin
      WriteLn(Format('%-15s %s', [KIT_BROWSER_NAMES[b], IfThen(not st.Present, _('không có'), IfThen(st.Registered,   {noi18n}
        _('đã kết nối'), _('chưa kết nối')))]));
      if st.Registered then
        WriteLn('                ' + st.Detail);   {noi18n}
      Continue;
    end;
    // có danh sách → đúng các trình duyệt đó (kể cả chưa thấy thư mục)
    if lst = '' then
    begin
      if not st.Present then
        Continue;
    end
    else if Pos(LowerCase(StringReplace(StringReplace(KIT_BROWSER_NAMES[b], 'Google ', '', []), 'Microsoft ', '', [])), lst) = 0 then   {noi18n}
      Continue;
    if HasOpt('--browser-install') then
      ok := KitBrowserInstall('tck', exe, b, m)   {noi18n}
    else
      ok := KitBrowserUninstall('tck', b, m);   {noi18n}
    WriteLn(m);
    if not ok then
      Result := 1;
  end;
end;

function RunCli: Integer;
var
  u: TUpdateInfo;
  m: string;
begin
  Result := 0;
  Store.Load;
  if OptVal('--lang') <> '' then
    I18nInit(OptVal('--lang'))
  else
    I18nInit(Store.Settings.Lang);
  LoadRules;
  KitLinkInit;
  if HasOpt('--version') then
    WriteLn(AppName + ' ' + AppVersion)
  else if HasOpt('--capabilities') then
    WriteLn(KitCapabilitiesJson('tck', AppVersion, TCK_CAPS))   {noi18n}
  else if HasOpt('--find-app') then
    WriteLn(KitFindAppText(OptVal('--find-app'), Result))
  else if HasOpt('--help') or HasOpt('-h') then
    Help
  else if HasOpt('--mcp-clients') or HasOpt('--mcp-install') or HasOpt('--mcp-uninstall') then
    Result := CmdMcpClients
  else if HasOpt('--browser-status') or HasOpt('--browser-install') or HasOpt('--browser-uninstall') then
    Result := CmdBrowser
  else if HasOpt('--mcp-config') then
    WriteLn(McpConfigSnippet)
  else if HasOpt('--mcp') then
    Result := RunMcpServer
  else if HasOpt('--disk') then
    WriteLn(DiskText(False))
  else if HasOpt('--scan') then
    Result := CmdScan
  else if HasOpt('--usb-junk') then
    Result := CmdUsbJunk   // trước --clean: --usb-junk <ổ> --clean --yes
  else if HasOpt('--extensions') then
    Result := CmdExtensions
  else if HasOpt('--browser-check') then
    Result := CmdBrowserCheck
  else if HasOpt('--malware-scan') then
    Result := CmdMalwareScan
  else if HasOpt('--malware-update') then
    Result := CmdMalwareUpdate
  else if HasOpt('--malware') then
    Result := CmdMalware
  else if HasOpt('--clean') then
    Result := CmdClean(False)
  else if HasOpt('--auto') then
  begin
    ForecastRecord;   // lịch dọn tự động cũng ghi chỗ trống mỗi ngày cho Dự báo dung lượng
    Result := CmdClean(True);
  end
  else if HasOpt('--explain') then
    Result := CmdExplain
  else if HasOpt('--paths') then
    Result := CmdPaths
  else if HasOpt('--rules-json') then
    WriteLn(EmbeddedRulesJson)
  else if HasOpt('--update-rules') then
    Result := CmdUpdateRules
  else if HasOpt('--rules') then
    Result := CmdRules
  else if HasOpt('--history') then
  begin
    RecoverInterruptedRuns;
    Result := CmdHistory;
  end
  else if HasOpt('--report') then
    Result := CmdReport
  else if HasOpt('--restore') then
    Result := CmdRestore
  else if HasOpt('--undo') then
    Result := CmdUndo
  else if HasOpt('--purge') then
    Result := CmdPurge
  else if HasOpt('--quarantine') then
    WriteLn(Format(_('Đang cách ly: %s (tự xả sau %d ngày)'), [HumanBytes(QuarantineBytes),
      Store.Settings.QuarantineDays]))
  else if HasOpt('--zalo') then
    Result := CmdZalo
  else if HasOpt('--move-zalo') then
    Result := CmdMoveZalo(False)
  else if HasOpt('--unmove-zalo') then
    Result := CmdMoveZalo(True)
  else if HasOpt('--relocate') then
    Result := CmdRelocate
  else if HasOpt('--apps') then
    Result := CmdApps
  else if HasOpt('--projects') then
    Result := CmdProjects
  else if HasOpt('--upgrade-ready') then
    Result := CmdUpgradeReady
  else if HasOpt('--forecast') then
    Result := CmdForecast
  else if HasOpt('--sdks') then
    Result := CmdSdks
  else if HasOpt('--policy') then
    Result := CmdPolicy
  else if HasOpt('--running') then
    Result := CmdRunning
  else if HasOpt('--clipboard') then
    Result := CmdClipboard
  else if HasOpt('--explorer-menu') then
    Result := CmdExplorerMenu
  else if HasOpt('--installed') then
    Result := CmdInstalled
  else if HasOpt('--leftovers') then
    Result := CmdLeftovers
  else if HasOpt('--system-apps') then
    Result := CmdSysApps
  else if HasOpt('--startup-apps') then
    Result := CmdStartupApps
  else if HasOpt('--move') then
    Result := CmdRelMove(False)
  else if HasOpt('--move-back') then
    Result := CmdRelMove(True)
  else if HasOpt('--compact-info') then
    Result := CmdCompact(0)
  else if HasOpt('--compact') then
    Result := CmdCompact(1)
  else if HasOpt('--uncompact') then
    Result := CmdCompact(2)
  else if HasOpt('--compact-os') then
    Result := CmdCompactOs
  else if HasOpt('--ai-dedup') then
    Result := CmdAi(2)
  else if HasOpt('--ai-dups') then
    Result := CmdAi(1)
  else if HasOpt('--ai') then
    Result := CmdAi(0)
  else if HasOpt('--outdated') then
    Result := CmdOutdated
  else if HasOpt('--upgrade') then
    Result := CmdUpgrade
  else if HasOpt('--schedule') then
    Result := CmdSchedule
  else if HasOpt('--license') or HasOpt('--machine-id') then
    Result := CmdLicense
  else if HasOpt('--activate') then
    Result := CmdActivate
  else if HasOpt('--deactivate') then
  begin
    if RemoveLicense(m) then
      Result := 0
    else
      Result := 1;
    if m <> '' then
      WriteLn(m);
  end
  else if HasOpt('--check-update') then
  begin
    u := CheckForUpdate;
    if not u.Ok then
      WriteLn(u.Err)
    else if u.Newer then
      WriteLn(Format(_('Có bản mới %s.'), [u.Version]))
    else
      WriteLn(_('Đang dùng bản mới nhất.'));
  end;
end;

end.
