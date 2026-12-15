{ tCleanKit – máy chủ MCP (Model Context Protocol) qua stdio: `tCleanKit-cli --mcp`. Cho trợ lý AI (Claude Desktop,
  Claude Code, ứng dụng hỗ trợ MCP khác) xem dung lượng ổ đĩa, quét rác, giải thích quy tắc, kho model AI, phần mềm cũ,
  lịch sử dọn – NGAY TRÊN MÁY NGƯỜI DÙNG; tCleanKit không gửi dữ liệu đi đâu.
  An toàn:
    - công cụ đọc luôn bật; công cụ dọn / hoàn tác chỉ khi bật Cài đặt › Trợ lý AI (McpWrite) và có Pro (pfMcpWrite);
    - dọn 2 bước: plan_clean trả kế hoạch + mã xác nhận 6 số (10 phút) → trợ lý phải hỏi người dùng → clean_confirm(mã);
    - dọn qua MCP theo cách dọn của người dùng (mặc định: mục Cân nhắc / Chuyên gia vào cách ly), ghi lịch sử nguồn "mcp".
  Giao thức: JSON-RPC 2.0, mỗi thông điệp một dòng trên stdin / stdout; nhật ký ra stderr. }
unit tck_mcp;


{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpjson;

type
  TMcpHandler = function(Args: TJSONObject; out IsError: Boolean): string;
  TMcpTool = record
    Name, Title, Desc, Schema: string;   // Schema: JSON Schema của tham số
    ReadOnly, Destructive: Boolean;
    Handler: TMcpHandler;
  end;

{ đăng ký thêm công cụ (unit khác gọi ở initialization) }
procedure McpRegister(const Name, Title, Desc, Schema: string; ReadOnly: Boolean; Handler: TMcpHandler);
{ vòng lặp stdio – trả về mã thoát }
function RunMcpServer: Integer;
{ xử lý một thông điệp (dùng cho kiểm thử); '' nếu là thông báo không cần trả lời }
function McpHandleLine(const Line: string): string;
{ đoạn cấu hình mẫu cho Claude Desktop (claude_desktop_config.json) }
function McpConfigSnippet: string;

{ tiện ích cho handler }
function ArgStr(Args: TJSONObject; const Name: string; const Def: string = ''): string;
function ArgInt(Args: TJSONObject; const Name: string; Def: Integer): Integer;
function ArgBool(Args: TJSONObject; const Name: string; Def: Boolean): Boolean;

implementation

uses
  StrUtils, Math, jsonparser, tck_brand, tck_sys, tck_i18n, tck_rules, tck_scan, tck_model, tck_clean, tck_jobs,
  tck_ai, tck_soft, tck_pro, tck_sched;

var
  Tools: array of TMcpTool;

procedure McpRegister(const Name, Title, Desc, Schema: string; ReadOnly: Boolean; Handler: TMcpHandler);
begin
  SetLength(Tools, Length(Tools) + 1);
  Tools[High(Tools)].Name := Name;
  Tools[High(Tools)].Title := Title;
  Tools[High(Tools)].Desc := Desc;
  Tools[High(Tools)].Schema := Schema;
  Tools[High(Tools)].ReadOnly := ReadOnly;
  Tools[High(Tools)].Destructive := not ReadOnly;
  Tools[High(Tools)].Handler := Handler;
end;

function ArgStr(Args: TJSONObject; const Name: string; const Def: string): string;
var
  d: TJSONData;
begin
  Result := Def;
  if Args = nil then
    Exit;
  d := Args.Find(Name);
  if (d <> nil) and not (d.JSONType in [jtNull, jtArray, jtObject]) then
    Result := d.AsString;
end;

function ArgInt(Args: TJSONObject; const Name: string; Def: Integer): Integer;
begin
  Result := StrToIntDef(ArgStr(Args, Name, IntToStr(Def)), Def);
end;

function ArgBool(Args: TJSONObject; const Name: string; Def: Boolean): Boolean;
var
  v: string;
begin
  v := LowerCase(ArgStr(Args, Name, ''));
  if v = '' then
    Result := Def
  else
    Result := (v = 'true') or (v = '1');
end;


const
  S_NONE = '{"type":"object","properties":{}}';  {noi18n}
  S_RULES = '{"type":"object","properties":{"rules":{"type":"string","description":"Comma-separated rule ids or group ids (system, browser, apps, ai, dev, server). Empty = the user''s current selection."}}}';  {noi18n}

function McpWriteAllowed(out Msg: string): Boolean;
begin
  Msg := '';
  if not Store.Settings.McpWrite then
    Msg := _('Người dùng chưa cho trợ lý AI dọn (Cài đặt › Trợ lý AI).')
  else if not ProAllowed(pfMcpWrite) then
    Msg := ProLockedMsg(pfMcpWrite);
  Result := Msg = '';
end;

function TDiskStatus(Args: TJSONObject; out IsError: Boolean): string;
begin
  IsError := False;
  Result := DiskText(True);
end;

function TListRules(Args: TJSONObject; out IsError: Boolean): string;
var
  i: Integer;
  r: TRule;
begin
  IsError := False;
  Result := Format('rules v%d (%s)', [RulesVersion, RulesDate]) + LineEnding + LineEnding +   {noi18n}
    '| id | ' + _('Nhóm') + ' | ' + _('Mục') + ' | ' + _('Mức') + ' | ' + _('Chọn') + ' | Pro |' + LineEnding +
    '|---|---|---|---|---|---|' + LineEnding;
  for i in ApplicableIdx do
  begin
    r := Rules[i];
    Result := Result + '| ' + r.Id + ' | ' + r.Group + ' | ' + RuleName(r) + ' | ' + RiskName(r.Risk) + ' | ' +
      IfThen(Store.RuleSelected(r.Id, r.DefaultOn), 'x', '') + ' | ' + IfThen(r.Pro, 'x', '') + ' |' + LineEnding;
  end;
end;

function TExplainRule(Args: TJSONObject; out IsError: Boolean): string;
var
  k: Integer;
  r: TRule;
  p: string;
begin
  k := RuleIndex(ArgStr(Args, 'id'));
  IsError := k < 0;
  if IsError then
    Exit(_('Không có quy tắc này – dùng list_rules để xem mã.'));
  r := Rules[k];
  Result := '## ' + RuleName(r) + ' (' + r.Id + ')' + LineEnding + RuleDesc(r) + LineEnding + LineEnding +
    _('Mức:') + ' ' + RiskName(r.Risk) + LineEnding;
  if Length(r.Close) > 0 then
    Result := Result + _('Cần đóng:') + ' ' + string.Join(', ', r.Close) + LineEnding;
  if r.Admin then
    Result := Result + _('Cần quyền quản trị.') + LineEnding;
  if Length(r.Paths) > 0 then
  begin
    Result := Result + _('Đường dẫn:') + LineEnding;
    for p in r.Paths do
      Result := Result + '- ' + p + LineEnding;
  end;
  if r.Masks <> '' then
    Result := Result + _('Mẫu tên tệp:') + ' ' + r.Masks + LineEnding;
  if r.MinAge > 0 then
    Result := Result + Format(_('Chỉ tệp cũ hơn %d ngày.'), [r.MinAge]) + LineEnding;
  Result := Result + LineEnding + _('Cách tự dọn:') + ' ' + RuleHow(r);
end;

function TScanJunk(Args: TJSONObject; out IsError: Boolean): string;
var
  ids: TStringArray;
  res: TRuleResults;
  sk: TStringList;
begin
  IsError := False;
  ids := SplitIds(ArgStr(Args, 'rules'));
  sk := TStringList.Create;
  try
    res := ScanSync(PickRules(ids, False, sk));
    try
      ApplySelection(res, ids);
      Result := ResultsMarkdown(res);
      if sk.Count > 0 then
        Result := Result + LineEnding + LineEnding + _('Bỏ qua:') + LineEnding + sk.Text;
    finally
      FreeResults(res);
    end;
  finally
    sk.Free;
  end;
end;

function TAiCaches(Args: TJSONObject; out IsError: Boolean): string;
var
  st: TAiStore;
  files: TAiFiles;
  f: TAiFile;
  stores: TAiStores;
begin
  IsError := False;
  stores := AiStores;
  if Length(stores) = 0 then
    Exit(_('Không thấy kho model AI nào (Ollama, Hugging Face, LM Studio, thư mục tự thêm).'));
  Result := '| ' + _('Kho') + ' | ' + _('Thư mục') + ' | ' + _('Dung lượng') + ' | ' + _('Tệp model') + ' |' +
    LineEnding + '|---|---|---|---|' + LineEnding;
  for st in stores do
    Result := Result + Format('| %s | %s | %s | %d |', [AiStoreName(st.Kind), st.Dir, HumanBytes(st.Bytes),
      st.Models]) + LineEnding;
  files := AiModelFiles(stores);
  if Length(files) > 0 then
  begin
    Result := Result + LineEnding + '| Model | ' + _('Dung lượng') + ' | ' + _('Kho') + ' |' + LineEnding +
      '|---|---|---|' + LineEnding;
    for f in files do
      Result := Result + Format('| %s | %s | %s |', [f.Name, HumanBytes(f.Size), AiStoreName(f.Store)]) + LineEnding;
  end;
end;

function TListHistory(Args: TJSONObject; out IsError: Boolean): string;
var
  i: Integer;
  r: TRunInfo;
begin
  IsError := False;
  Store.LoadRuns;
  if Length(Store.Runs) = 0 then
    Exit(_('Chưa có lần dọn nào.'));
  Result := '| run | ' + _('Thời gian') + ' | ' + _('Nguồn') + ' | ' + _('Đã dọn') + ' | ' + _('Đang cách ly') + ' | ' +
    _('Tình trạng') + ' |' + LineEnding + '|---|---|---|---|---|---|' + LineEnding;
  for i := High(Store.Runs) downto Max(0, High(Store.Runs) - 29) do
  begin
    r := Store.Runs[i];
    Result := Result + Format('| %s | %s | %s | %s | %s | %s |', [r.Id, FormatDateTime('yyyy-mm-dd hh:nn', r.At),
      r.Source, HumanBytes(r.Bytes), HumanBytes(r.Quarantined), IfThen(r.Undone, _('đã hoàn tác'),
      IfThen(r.Purged, _('đã xả cách ly'), ''))]) + LineEnding;
  end;
end;

function TOutdatedTool(Args: TJSONObject; out IsError: Boolean): string;
var
  items: TOutdatedArray;
  it: TOutdated;
  err: string;
begin
  IsError := not ListOutdated(items, err);
  if IsError then
    Exit(err);
  if Length(items) = 0 then
    Exit(_('Mọi phần mềm đã là bản mới nhất.'));
  Result := '| ' + _('Phần mềm') + ' | Id | ' + _('Đang dùng') + ' | ' + _('Bản mới') + ' |' + LineEnding +
    '|---|---|---|---|' + LineEnding;
  for it in items do
    Result := Result + Format('| %s | %s | %s | %s |', [it.Name, it.Id, it.Current, it.Available]) + LineEnding;
end;

function TPlanClean(Args: TJSONObject; out IsError: Boolean): string;
var
  ids: TStringArray;
  res: TRuleResults;
  code, msg: string;
  x: TRuleResult;
begin
  IsError := not McpWriteAllowed(msg);
  if IsError then
    Exit(msg);
  ids := SplitIds(ArgStr(Args, 'rules'));
  res := ScanSync(PickRules(ids, False, nil));
  try
    ApplySelection(res, ids);
    if TotalBytes(res, True) <= 0 then
      Exit(_('Không có gì để dọn trong các mục đã chọn.'));
    code := SavePlan(res);
    Result := '## ' + _('Kế hoạch dọn') + LineEnding + ResultsMarkdown(res) + LineEnding + LineEnding;
    for x in res do
      if x.Selected and x.Available and (x.Rule.Kind <> rkReport) then
        Result := Result + '- ' + x.Rule.Id + ': ' + ActionName(ActionFor(x.Rule, Store.Settings.CleanMode)) +
          LineEnding;
    Result := Result + LineEnding + Format(_('Mã xác nhận: %s (hết hạn sau 10 phút).'), [code]) + ' ' +
      _('Hãy cho người dùng xem kế hoạch này và chỉ gọi clean_confirm khi người dùng đồng ý.');
  finally
    FreeResults(res);
  end;
end;

function TCleanConfirm(Args: TJSONObject; out IsError: Boolean): string;
var
  ids: TStringArray;
  res: TRuleResults;
  job: TCleanJob;
  msg: string;
begin
  IsError := not McpWriteAllowed(msg);
  if IsError then
    Exit(msg);
  IsError := not CheckPlan(ArgStr(Args, 'confirm_code'), ids);
  if IsError then
    Exit(_('Mã xác nhận sai hoặc đã hết hạn – gọi lại plan_clean.'));
  ClearPlan;
  res := ScanSync(PickRules(ids, False, nil));
  job := TCleanJob.Create('mcp');
  try
    ApplySelection(res, ids);
    job.Execute(res);
    Result := Format(_('Đã dọn %s (%d tệp) – giải phóng ngay %s, cách ly %s. Mã lần dọn: %s (hoàn tác: undo_run).'),
      [HumanBytes(job.Run.Bytes), job.Run.Files, HumanBytes(job.Run.Freed), HumanBytes(job.Run.Quarantined),
      job.Run.Id]);
    if job.Run.Failed > 0 then
      Result := Result + LineEnding + Format(_('%d mục không dọn được (đang dùng / không có quyền).'), [job.Run.Failed]);
  finally
    job.Free;
    FreeResults(res);
  end;
end;

function TUndoRun(Args: TJSONObject; out IsError: Boolean): string;
var
  ok, fail: Integer;
  msg: string;
begin
  IsError := not McpWriteAllowed(msg);
  if IsError then
    Exit(msg);
  IsError := not UndoRun(ArgStr(Args, 'run'), ok, fail);
  if IsError and (ok = 0) then
    Exit(_('Lần dọn này không có tệp nào đang cách ly (tệp xoá hẳn / lệnh dọn không hoàn tác được).'));
  Result := Format(_('Đã trả lại %d tệp, %d tệp không trả được (đã có tệp mới cùng tên).'), [ok, fail]);
end;

procedure RegisterCore;
begin
  McpRegister('disk_status', 'Disk status', 'Dung lượng còn trống của các ổ đĩa và dung lượng đang cách ly.',  {noi18n}
    S_NONE, True, @TDiskStatus);
  McpRegister('list_rules', 'Cleaning rules', 'Các quy tắc dọn dùng được trên máy này: mã, nhóm, mức an toàn, đang chọn.',  {noi18n}
    S_NONE, True, @TListRules);
  McpRegister('explain_rule', 'Explain rule', 'Giải thích một quy tắc: xoá gì, ở đâu, mức an toàn, cách tự dọn bằng tay.',  {noi18n}
    '{"type":"object","properties":{"id":{"type":"string"}},"required":["id"]}', True, @TExplainRule);  {noi18n}
  McpRegister('scan_junk', 'Scan junk', 'Quét rác (chỉ đọc): dung lượng có thể dọn theo từng quy tắc.', S_RULES, True,  {noi18n}
    @TScanJunk);
  McpRegister('list_ai_caches', 'AI model stores', 'Kho model AI trên máy (Ollama, Hugging Face, LM Studio…) và các tệp model lớn.',  {noi18n}
    S_NONE, True, @TAiCaches);
  McpRegister('list_history', 'Clean history', 'Các lần dọn gần đây: dung lượng, cách ly, hoàn tác.', S_NONE, True,  {noi18n}
    @TListHistory);
  McpRegister('list_outdated', 'Outdated software', 'Phần mềm có bản mới (winget / apt / Homebrew) – chỉ liệt kê.',  {noi18n}
    S_NONE, True, @TOutdatedTool);
  McpRegister('plan_clean', 'Plan a clean', 'Bước 1: lập kế hoạch dọn và trả mã xác nhận. Không xoá gì.', S_RULES, True,  {noi18n}
    @TPlanClean);
  McpRegister('clean_confirm', 'Run planned clean', 'Bước 2: dọn theo kế hoạch – chỉ gọi sau khi người dùng đồng ý.',  {noi18n}
    '{"type":"object","properties":{"confirm_code":{"type":"string"}},"required":["confirm_code"]}', False,  {noi18n}
    @TCleanConfirm);
  McpRegister('undo_run', 'Undo a clean', 'Trả lại các tệp đang cách ly của một lần dọn (mã từ list_history).',  {noi18n}
    '{"type":"object","properties":{"run":{"type":"string"}},"required":["run"]}', False, @TUndoRun);  {noi18n}
end;


function Reply(Id: TJSONData; Res: TJSONData): string;
var
  o: TJSONObject;
begin
  o := TJSONObject.Create;
  try
    o.Add('jsonrpc', '2.0');
    if Id <> nil then
      o.Add('id', Id.Clone)
    else
      o.Add('id', TJSONNull.Create);
    o.Add('result', Res);
    Result := o.AsJSON;
  finally
    o.Free;
  end;
end;

function ErrReply(Id: TJSONData; Code: Integer; const Msg: string): string;
var
  o, e: TJSONObject;
begin
  o := TJSONObject.Create;
  try
    o.Add('jsonrpc', '2.0');
    if Id <> nil then
      o.Add('id', Id.Clone)
    else
      o.Add('id', TJSONNull.Create);
    e := TJSONObject.Create;
    e.Add('code', Code);
    e.Add('message', Msg);
    o.Add('error', e);
    Result := o.AsJSON;
  finally
    o.Free;
  end;
end;

function ToolsList: TJSONObject;
var
  a: TJSONArray;
  t, ann: TJSONObject;
  i: Integer;
  sch: TJSONData;
begin
  a := TJSONArray.Create;
  for i := 0 to High(Tools) do
  begin
    t := TJSONObject.Create;
    t.Add('name', Tools[i].Name);
    t.Add('title', Tools[i].Title);
    t.Add('description', Tools[i].Desc);
    try
      sch := GetJSON(Tools[i].Schema);
    except
      sch := GetJSON(S_NONE);
    end;
    t.Add('inputSchema', sch);
    ann := TJSONObject.Create;
    ann.Add('readOnlyHint', Tools[i].ReadOnly);
    ann.Add('destructiveHint', Tools[i].Destructive);
    ann.Add('openWorldHint', False);
    t.Add('annotations', ann);
    a.Add(t);
  end;
  Result := TJSONObject.Create;
  Result.Add('tools', a);
end;

function CallTool(Params: TJSONObject): TJSONObject;
var
  nm, txt: string;
  args: TJSONObject;
  i: Integer;
  isErr: Boolean;
  c: TJSONArray;
  item: TJSONObject;
begin
  nm := '';
  args := nil;
  if Params <> nil then
  begin
    nm := Params.Get('name', '');
    if Params.Find('arguments') is TJSONObject then
      args := TJSONObject(Params.Find('arguments'));
  end;
  isErr := True;
  txt := 'Unknown tool: ' + nm;  {noi18n}
  for i := 0 to High(Tools) do
    if Tools[i].Name = nm then
    begin
      try
        txt := Tools[i].Handler(args, isErr);
      except
        on E: Exception do
        begin
          isErr := True;
          txt := E.Message;
        end;
      end;
      Break;
    end;
  Result := TJSONObject.Create;
  c := TJSONArray.Create;
  item := TJSONObject.Create;
  item.Add('type', 'text');
  item.Add('text', txt);
  c.Add(item);
  Result.Add('content', c);
  Result.Add('isError', isErr);
end;

function McpHandleLine(const Line: string): string;
var
  j: TJSONData;
  o, res, info, caps, tl: TJSONObject;
  id: TJSONData;
  method, ver: string;
begin
  Result := '';
  if Trim(Line) = '' then
    Exit;
  try
    j := GetJSON(Line);
  except
    Exit(ErrReply(nil, -32700, 'Parse error'));  {noi18n}
  end;
  try
    if not (j is TJSONObject) then
      Exit(ErrReply(nil, -32600, 'Invalid Request'));  {noi18n}
    o := TJSONObject(j);
    id := o.Find('id');
    method := o.Get('method', '');
    if id = nil then
      Exit;   // thông báo (notifications/initialized…) – không trả lời
    if method = 'initialize' then
    begin
      ver := '2025-06-18';
      if (o.Find('params') is TJSONObject) then
        ver := TJSONObject(o.Find('params')).Get('protocolVersion', ver);
      if (ver <> '2024-11-05') and (ver <> '2025-03-26') and (ver <> '2025-06-18') then
        ver := '2025-06-18';
      res := TJSONObject.Create;
      res.Add('protocolVersion', ver);
      caps := TJSONObject.Create;
      tl := TJSONObject.Create;
      tl.Add('listChanged', False);
      caps.Add('tools', tl);
      res.Add('capabilities', caps);
      info := TJSONObject.Create;
      info.Add('name', 'tcleankit');
      info.Add('title', AppName);
      info.Add('version', AppVersion);
      res.Add('serverInfo', info);
      res.Add('instructions', 'tCleanKit: junk & cache cleaner running on the user''s own computer. ' +  {noi18n}
        'Start with disk_status and scan_junk; explain_rule tells what a rule deletes and how to clean it by hand. ' +  {noi18n}
        'Cleaning is two-step: plan_clean returns a plan and a confirmation code; show the plan to the user and ' +  {noi18n}
        'call clean_confirm only after the user agrees. Never invent rule ids; risky items go to quarantine (undo_run).');  {noi18n}
      Exit(Reply(id, res));
    end;
    if method = 'ping' then
      Exit(Reply(id, TJSONObject.Create));
    if method = 'tools/list' then
      Exit(Reply(id, ToolsList));
    if method = 'tools/call' then
    begin
      if o.Find('params') is TJSONObject then
        Exit(Reply(id, CallTool(TJSONObject(o.Find('params')))))
      else
        Exit(Reply(id, CallTool(nil)));
    end;
    if (method = 'resources/list') then
    begin
      res := TJSONObject.Create;
      res.Add('resources', TJSONArray.Create);
      Exit(Reply(id, res));
    end;
    if (method = 'prompts/list') then
    begin
      res := TJSONObject.Create;
      res.Add('prompts', TJSONArray.Create);
      Exit(Reply(id, res));
    end;
    Result := ErrReply(id, -32601, 'Method not found: ' + method);  {noi18n}
  finally
    j.Free;
  end;
end;

function RunMcpServer: Integer;
var
  line, outp: string;
begin
  Result := 0;
  WriteLn(StdErr, AppName + ' ' + AppVersion + ' MCP server (stdio) – ' + DataDir);  {noi18n}
  while not EOF(Input) do
  begin
    ReadLn(Input, line);
    outp := McpHandleLine(line);
    if outp <> '' then
    begin
      WriteLn(Output, outp);
      Flush(Output);
    end;
  end;
end;

function McpConfigSnippet: string;
var
  exe: string;
begin
  exe := CliPath;
  if not FileExists(exe) then
    exe := ExpandFileName(ParamStr(0));
  Result := '{' + LineEnding + '  "mcpServers": {' + LineEnding + '    "tcleankit": {' + LineEnding +
    '      "command": "' + StringReplace(exe, '\', '\\', [rfReplaceAll]) + '",' + LineEnding +
    '      "args": ["--mcp"]' + LineEnding + '    }' + LineEnding + '  }' + LineEnding + '}';  {noi18n}
end;

initialization
  RegisterCore;

end.
