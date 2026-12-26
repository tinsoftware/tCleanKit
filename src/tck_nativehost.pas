{ tCleanKit – chương trình nhận của extension trình duyệt "tKit tinsoftware" (Native Messaging, tkit_browser – bản gốc tFolderAudit).
  Trình duyệt chạy tCleanKit-cli với tham số chrome-extension://… (Firefox: <tệp khai báo> tkit@tinsoftware.net) → NativeHostRun
  (tckcli.lpr gọi trước mọi xử lý khác).
  AN TOÀN: chương trình nhận KHÔNG XOÁ GÌ – chỉ mở bản giao diện ở đúng trang (tck.clean, tck.browsers, tkit.open), đọc lịch sử app
  đã ghi (tkit.status) và quét nhanh CHỈ ĐỌC (tck.scan – có giới hạn thời gian, bỏ loại quy tắc chậm: Docker, lệnh hệ thống).
  Dọn luôn làm trong cửa sổ tCleanKit (qua tck_clean, cách ly / hoàn tác).
  Hợp đồng: PROTOCOL.md (repo tinsoftware/tKit-extension) · quy tắc chung: skill tkit-link mục 7d. Không LCL. }
unit tck_nativehost;

{$mode objfpc}{$H+}

interface

uses
  fpjson;

const
  { tck.scan: quét tối đa chừng này rồi dừng, trả phần đã quét (extension chờ, không treo popup) }
  TCK_EXT_SCAN_MS = 10000;
  { trang "rác trình duyệt" của bản giao diện (`--page browser` → Dọn tuỳ chọn lọc nhóm Trình duyệt) }
  TCK_BROWSER_PAGE = 'browser';   {noi18n}

{ chạy vòng phục vụ tới khi trình duyệt đóng cổng nối }
procedure NativeHostRun;
{ tên trang (đã dịch) – dùng cho tkit.hello }
function TckPageLabel(const Id: string): string;
{ các dòng của tkit.status (tách riêng để kiểm thử) }
function TckStatusJson: TJSONObject;

implementation

uses
  Classes, SysUtils, StrUtils, Math, DateUtils, tkit_link, tkit_browser, tck_brand, tck_sys, tck_i18n, tck_model,
  tck_kitlink, tck_license, tck_rules, tck_scan, tck_jobs;

{ ---------------------------------------------------------------- tiện ích }

{ chữ theo ngôn ngữ extension gửi (vi / en), không thì theo cài đặt app }
procedure UseLang;
var
  l: string;
begin
  l := KitNativeLang;
  if (l <> 'vi') and (l <> 'en') then
    l := Store.Settings.Lang;
  if l = '' then
    l := 'auto';   {noi18n}
  if l <> CurLang then
    I18nInit(l);
end;

function TckPageLabel(const Id: string): string;
begin
  case Id of
    'clean': Result := _('Dọn dẹp');
    'details': Result := _('Dọn tuỳ chọn');
    'storage': Result := _('Dung lượng');
    'ai': Result := _('AI & Lập trình');
    'apps': Result := _('Dữ liệu ứng dụng');
    'software': Result := _('Phần mềm');
    'history': Result := _('Lịch sử & cách ly');
    'settings': Result := _('Cài đặt');
    'browser': Result := _('Bộ nhớ đệm trình duyệt');
  else
    Result := Id;
  end;
end;

function FmtWhen(T: TDateTime): string;
var
  fs: TFormatSettings;
begin
  fs := DefaultFormatSettings;
  fs.TimeSeparator := ':';
  if IsVi then
  begin
    fs.DateSeparator := '/';
    Result := FormatDateTime('dd/mm/yyyy hh:nn', T, fs);   {noi18n}
  end
  else
  begin
    fs.DateSeparator := '-';
    Result := FormatDateTime('yyyy/mm/dd hh:nn', T, fs);   {noi18n}
  end;
end;

{ mở bản giao diện tCleanKit với tham số (đã KitQuote) – tách khỏi Job của trình duyệt (KitNativeLaunch) }
function LaunchGui(const Args: array of string; out ErrCode, ErrMsg: string): Boolean;
var
  f: TKitFound;
  gui: string;
begin
  Result := False;
  f := KitFind('tck');   {noi18n}
  // bản dòng lệnh không mở được thẻ giao diện – ghi danh chỉ có tCleanKit-cli thì thử tCleanKit cạnh nó
  if (not f.Ok) or SameText(ExpandFileName(f.Path), ExpandFileName(ParamStr(0))) then
  begin
    gui := ExeDir + ExeName('tCleanKit');   {noi18n}
    f.Ok := FileExists(gui) and not SameText(ExpandFileName(gui), ExpandFileName(ParamStr(0)));
    if f.Ok then
      f.Path := gui;
  end;
  if not f.Ok then
  begin
    ErrCode := 'not_found';   {noi18n}
    ErrMsg := _('Không thấy bản giao diện tCleanKit trên máy này (tCleanKit.exe cạnh tCleanKit-cli.exe).');
    Exit;
  end;
  Result := KitNativeLaunch(f, Args);
  if not Result then
  begin
    ErrCode := 'internal';   {noi18n}
    ErrMsg := _('Không mở được tCleanKit.');
  end;
end;

{ ---------------------------------------------------------------- lệnh }

{ tck.clean / tck.browsers: chỉ mở tCleanKit ở trang Page – người dùng tự quét / chọn / dọn trong cửa sổ app }
function DoOpenPage(const Page, Title: string; out ErrCode, ErrMsg: string): TJSONData;
var
  r: TJSONObject;
begin
  Result := nil;
  if not LaunchGui(['--page', Page], ErrCode, ErrMsg) then
    Exit;
  r := KitResult(Title, _('Đã mở trong tCleanKit'), 'ok');
  KitResultRow(r, _('Trang'), TckPageLabel(Page));
  KitResultText(r, _('Chọn mục rồi bấm Dọn trong cửa sổ tCleanKit. Extension không xoá gì; tệp dọn vào cách ly, hoàn tác được ở Lịch sử & cách ly.'));
  Result := r;
end;

{ tkit.status: lần dọn gần nhất (runs.json) + lần quét gần nhất (settings.json) – chỉ đọc tệp app đã ghi, không quét ổ đĩa }
function TckStatusJson: TJSONObject;
var
  lines: TJSONArray;
  i, last: Integer;
  r: TRunInfo;
begin
  lines := TJSONArray.Create;
  Store.LoadRuns;
  last := -1;
  for i := High(Store.Runs) downto 0 do
    if not Store.Runs[i].Undone then
    begin
      last := i;
      Break;
    end;
  if last >= 0 then
  begin
    r := Store.Runs[last];
    lines.Add(TJSONObject.Create(['icon', 'sparkles', 'level', 'ok', 'text',   {noi18n}
      Format(_('Lần dọn gần nhất: %s · %s'), [FmtWhen(r.At), HumanBytes(r.Bytes)]) + ' · ' +
      Format(_('tổng %s'), [HumanBytes(TotalFreed)])]));
  end
  else
    lines.Add(TJSONObject.Create(['icon', 'sparkles', 'level', 'info', 'text', _('Chưa dọn lần nào.')]));   {noi18n}
  if (Store.Settings.LastScanAt > 0) and (Store.Settings.LastScanBytes > 0) then
    lines.Add(TJSONObject.Create(['icon', 'scan', 'text',   {noi18n}
      Format(_('Lần quét gần nhất (%s): %s có thể dọn'), [FmtWhen(Store.Settings.LastScanAt),
        HumanBytes(Store.Settings.LastScanBytes)]),
      'level', IfThen(Store.Settings.LastScanBytes >= Int64(1024) * 1024 * 1024, 'warn', 'info')]));   {noi18n}
  Result := TJSONObject.Create(['lines', lines, 'badge', '']);
end;

{ tck.scan: quét nhanh CHỈ ĐỌC các quy tắc đang chọn (như nút Quét của thẻ Dọn dẹp), bỏ Docker / lệnh hệ thống (chậm),
  dừng sau TCK_EXT_SCAN_MS. Không ghi gì (không cả settings.json – bản giao diện có thể đang mở). }
function DoScan(out ErrCode, ErrMsg: string): TJSONData;
var
  all, idx: TIntegerArray;
  i, k, j, done, total, n, cnt: Integer;
  th: TScanThread;
  t0: QWord;
  cur, txt: string;
  files, bytes, tot: Int64;
  part: Boolean;
  res: TRuleResults;
  tmp: TRuleResult;
  r: TJSONObject;
  tb: TJSONArray;
begin
  Result := nil;
  ErrCode := '';
  ErrMsg := '';
  LoadRules;
  all := PickRules(nil, False, nil);
  idx := nil;
  for i in all do
    if not (Rules[i].Kind in [rkDocker, rkCommand]) then
    begin
      SetLength(idx, Length(idx) + 1);
      idx[High(idx)] := i;
    end;
  if Length(idx) = 0 then
  begin
    ErrCode := 'not_found';   {noi18n}
    ErrMsg := _('Chưa chọn nhóm rác nào – mở tCleanKit › Dọn tuỳ chọn để chọn.');
    Exit;
  end;
  t0 := GetTickCount64;
  part := False;
  th := TScanThread.Create(idx, Store.Settings.Excludes);
  try
    while not th.Done do
    begin
      Sleep(250);
      th.Job.Progress(cur, files, bytes, done, total);
      KitNativeProgress(done, total, cur + ' · ' + HumanBytes(bytes));
      if (GetTickCount64 - t0 > TCK_EXT_SCAN_MS) and not th.Job.Cancelled then
      begin
        th.Job.Cancel;
        part := True;
      end;
    end;
    th.WaitFor;
    res := th.Job.Results;
    th.Job.Results := nil;
  finally
    th.Free;
  end;
  try
    ApplySelection(res, nil);
    // lớn trước
    for i := 0 to High(res) - 1 do
      for k := i + 1 to High(res) do
        if res[k].Bytes > res[i].Bytes then
        begin
          tmp := res[i];
          res[i] := res[k];
          res[k] := tmp;
        end;
    tot := 0;
    cnt := 0;
    n := 0;
    tb := TJSONArray.Create;
    for i := 0 to High(res) do
    begin
      if (res[i].Bytes <= 0) or (res[i].Rule.Kind = rkReport) then
        Continue;
      Inc(tot, res[i].Bytes);
      Inc(cnt, res[i].Count);
      Inc(n);
      if tb.Count < 15 then
      begin
        txt := '';
        if res[i].Running <> '' then
          txt := Format(_('đang mở: %s'), [res[i].Running]);
        tb.Add(TJSONArray.Create([RuleName(res[i].Rule), HumanBytes(res[i].Bytes), RiskName(res[i].Rule.Risk), txt]));
      end;
    end;
    j := Round((GetTickCount64 - t0) / 1000);
    if tot > 0 then
      r := KitResult(_('Quét nhanh rác'), Format(_('%s có thể dọn · %d nhóm · %d tệp · %d giây'), [HumanBytes(tot), n, cnt, j]),
        IfThen(tot >= Int64(1024) * 1024 * 1024, 'warn', 'ok'))   {noi18n}
    else
      r := KitResult(_('Quét nhanh rác'), Format(_('Máy sạch – không thấy rác ở các nhóm đang chọn · %d giây'), [j]), 'ok');   {noi18n}
    if tb.Count > 0 then
      r.Add('table', TJSONObject.Create(['cols', TJSONArray.Create([_('Nhóm rác'), _('Dung lượng'), _('Mức an toàn'), _('Ghi chú')]),
        'rows', tb]))   {noi18n}
    else
      tb.Free;
    r.Add('bytes', tot);   {noi18n}
    r.Add('partial', part);   {noi18n}
    if part then
      KitResultText(r, Format(_('Mới quét một phần (giới hạn %d giây cho extension) – mở tCleanKit để quét đủ.'), [TCK_EXT_SCAN_MS div 1000]) +
        ' ' + _('Chỉ đọc: extension không xoá gì; dọn trong cửa sổ tCleanKit (vào cách ly, hoàn tác được).'))
    else
      KitResultText(r, _('Chỉ đọc: extension không xoá gì; dọn trong cửa sổ tCleanKit (vào cách ly, hoàn tác được).') + ' ' +
        _('Docker và lệnh dọn hệ thống không quét ở đây – xem trong tCleanKit.'));
    KitResultButton(r, _('Dọn trong tCleanKit'), 'tkit.open', TJSONObject.Create(['page', 'clean']));   {noi18n}
    KitResultButton(r, TckPageLabel('details'), 'tkit.open', TJSONObject.Create(['page', 'details']));   {noi18n}
    Result := r;
  finally
    FreeResults(res);
  end;
end;

procedure Hello(H: TJSONObject);
var
  pg, ac: TJSONArray;
  i: Integer;
begin
  UseLang;
  pg := TJSONArray.Create;
  for i := 0 to High(TCK_PAGES) do
    pg.Add(TJSONObject.Create(['id', TCK_PAGES[i], 'label', TckPageLabel(TCK_PAGES[i])]));
  H.Add('pages', pg);
  ac := TJSONArray.Create;
  ac.Add(KitAction('tck.clean', _('Dọn rác máy tính'), 'sparkles', 'popup', 'any', 'action'));   {noi18n}
  ac.Add(KitAction('tck.browsers', _('Dọn bộ nhớ đệm trình duyệt'), 'globe', 'popup', 'any', 'action'));   {noi18n}
  ac.Add(KitAction('tck.scan', _('Quét nhanh rác'), 'scan', 'popup', 'any', 'read'));   {noi18n}
  H.Add('actions', ac);
  H.Add('pro', ProState in [psTrial, psLicensed]);
  H.Add('update', IfThen(KitCompareVersions(Store.Settings.UpdLatest, AppVersion) > 0, Store.Settings.UpdLatest, ''));
  H.Add('page', AppUrl);
end;

function Handler(const Method: string; Params: TJSONObject; out ErrCode, ErrMsg: string): TJSONData;
begin
  UseLang;
  ErrCode := '';
  ErrMsg := '';
  if Method = 'tck.clean' then
    Result := DoOpenPage('clean', _('Dọn rác máy tính'), ErrCode, ErrMsg)   {noi18n}
  else if Method = 'tck.browsers' then
    Result := DoOpenPage(TCK_BROWSER_PAGE, _('Dọn bộ nhớ đệm trình duyệt'), ErrCode, ErrMsg)
  else if Method = 'tck.scan' then
    Result := DoScan(ErrCode, ErrMsg)
  else if Method = 'tkit.status' then
    Result := TckStatusJson
  else
  begin
    Result := nil;
    ErrCode := 'unknown_method';   {noi18n}
  end;
end;

procedure NativeHostRun;
begin
  Store.Load;
  UseLang;
  KitLinkInit;   // nối dịch / ghi danh – tkit.open & tck.* cần KitFind('tck')
  KitNativeHostRun('tck', AppVersion, TCK_CAPS, TCK_PAGES, @Hello, @Handler);   {noi18n}
end;

end.
