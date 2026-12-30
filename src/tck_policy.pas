{ tCleanKit – chính sách của tổ chức (policy.json do bộ phận IT triển khai qua GPO / Intune / MDM).
  Chỉ đọc tệp chính sách; tệp sai định dạng → không áp dụng gì (Loaded = False, Err ghi lý do).
  Báo cáo tập trung: mỗi lần dọn thêm một dòng CSV vào <reportDir>/<tên máy>.csv (không bao giờ ném lỗi).
  Không phụ thuộc LCL. }
unit tck_policy;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tck_model;

type
  TPolicy = record
    Loaded: Boolean;
    Path, Org, Err: string;          // Err = lỗi đọc tệp (khi đó chính sách KHÔNG áp dụng, Loaded = False)
    Allow, Deny: TStringArray;       // mã quy tắc hoặc mã nhóm ('browser', 'dev'…); Allow rỗng = mọi quy tắc
    CleanMode: Integer;              // -1 = không đặt, còn lại CM_* của tck_model
    QuarantineDays: Integer;         // -1 = không đặt (1..90)
    Excludes: TStringArray;          // gộp vào danh sách loại trừ của Cài đặt
    LockSettings: Boolean;           // giao diện khoá các mục cài đặt tương ứng
    ReportDir: string;               // '' = không báo cáo tập trung; có thể là UNC \\máy\chia-sẻ\tck
  end;

var
  Policy: TPolicy;

{ tệp đầu tiên tồn tại trong: biến TCK_POLICY; Windows %ProgramData%\tinsoftware\tCleanKit\policy.json;
  Linux /etc/tcleankit/policy.json; macOS /Library/Application Support/tinsoftware/tCleanKit/policy.json; <ExeDir>/policy.json }
procedure LoadPolicy;
{ ghi đè CleanMode / QuarantineDays, gộp Excludes (không trùng) – chỉ khi Policy.Loaded }
procedure ApplyPolicy(St: TSettings);
function PolicyDenies(const RuleId, GroupId: string): Boolean;
{ thêm một dòng CSV mỗi lần dọn vào <ReportDir>/<tên máy>.csv (tạo mới: BOM UTF-8 + dòng tiêu đề):
  host,user,run id,time,source,files,bytes,freed,quarantined,failed,org – không ném lỗi, False nếu không ghi được }
function PolicyReportRun(const R: TRunInfo): Boolean;
{ policy.json mẫu đủ các khoá }
function PolicyTemplate: string;
{ mô tả nhiều dòng (đã dịch) cho CLI / Cài đặt }
function PolicySummary: string;

implementation

uses
  {$IFDEF UNIX}Unix,{$ENDIF}
  fpjson, jsonparser, tck_sys, tck_i18n;

const
  MAX_POLICY_SIZE = 1024 * 1024;
  CM_IDS: array[0..3] of string = ('risk', 'quarantine', 'recycle', 'delete');   {noi18n}

function PolicyPaths: TStringArray;

  procedure Add(const P: string);
  begin
    if P = '' then
      Exit;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := P;
  end;

begin
  Result := nil;
  Add(EnvUtf8('TCK_POLICY'));   {noi18n}
  {$IFDEF WINDOWS}
  if EnvUtf8('ProgramData') <> '' then   {noi18n}
    Add(IncludeTrailingPathDelimiter(EnvUtf8('ProgramData')) + 'tinsoftware\tCleanKit\policy.json');   {noi18n}
  {$ENDIF}
  {$IFDEF DARWIN}
  Add('/Library/Application Support/tinsoftware/tCleanKit/policy.json');   {noi18n}
  {$ELSE}
  {$IFDEF UNIX}
  Add('/etc/tcleankit/policy.json');   {noi18n}
  {$ENDIF}
  {$ENDIF}
  Add(IncludeTrailingPathDelimiter(ExeDir) + 'policy.json');   {noi18n}
end;

function ReadText(const FN: string; out Txt, Err: string): Boolean;
var
  fs: TFileStream;
begin
  Result := False;
  Txt := '';
  Err := '';
  try
    fs := TFileStream.Create(FN, fmOpenRead or fmShareDenyNone);
    try
      if fs.Size > MAX_POLICY_SIZE then
      begin
        Err := 'file too large';   {noi18n}
        Exit;
      end;
      SetLength(Txt, fs.Size);
      if fs.Size > 0 then
        fs.ReadBuffer(Txt[1], fs.Size);
    finally
      fs.Free;
    end;
    if Copy(Txt, 1, 3) = #$EF#$BB#$BF then
      Delete(Txt, 1, 3);
    Result := True;
  except
    on E: Exception do
      Err := E.Message;
  end;
end;

{ mảng chuỗi; khoá vắng → True, A = nil; sai kiểu → False }
function StrList(O: TJSONObject; const Key: string; out A: TStringArray; var Err: string): Boolean;
var
  d: TJSONData;
  i: Integer;
begin
  A := nil;
  d := O.Find(Key);
  if (d = nil) or (d.JSONType = jtNull) then
    Exit(True);
  if not (d is TJSONArray) then
  begin
    Err := Format('"%s" must be an array of strings', [Key]);   {noi18n}
    Exit(False);
  end;
  for i := 0 to TJSONArray(d).Count - 1 do
  begin
    if TJSONArray(d).Items[i].JSONType <> jtString then
    begin
      Err := Format('"%s" must be an array of strings', [Key]);   {noi18n}
      Exit(False);
    end;
    if Trim(TJSONArray(d).Items[i].AsString) <> '' then
    begin
      SetLength(A, Length(A) + 1);
      A[High(A)] := Trim(TJSONArray(d).Items[i].AsString);
    end;
  end;
  Result := True;
end;

function StrKey(O: TJSONObject; const Key: string; out V: string; var Err: string): Boolean;
var
  d: TJSONData;
begin
  V := '';
  d := O.Find(Key);
  if (d = nil) or (d.JSONType = jtNull) then
    Exit(True);
  Result := d.JSONType = jtString;
  if Result then
    V := Trim(d.AsString)
  else
    Err := Format('"%s" must be a string', [Key]);   {noi18n}
end;

function ParsePolicy(const Txt: string; var P: TPolicy): Boolean;
var
  j, d: TJSONData;
  o: TJSONObject;
  e, cm: string;
  i: Integer;
begin
  Result := False;
  e := '';
  try
    j := GetJSON(Txt);
  except
    on Ex: Exception do
    begin
      P.Err := 'invalid JSON: ' + Ex.Message;   {noi18n}
      Exit;
    end;
  end;
  try
    if not (j is TJSONObject) then
    begin
      P.Err := 'top level must be a JSON object';   {noi18n}
      Exit;
    end;
    o := TJSONObject(j);
    d := o.Find('version');
    if (d <> nil) and (d.JSONType <> jtNumber) then
    begin
      P.Err := '"version" must be a number';   {noi18n}
      Exit;
    end;
    if not StrKey(o, 'org', P.Org, e) or not StrList(o, 'allowRules', P.Allow, e) or   {noi18n}
      not StrList(o, 'denyRules', P.Deny, e) or not StrList(o, 'excludes', P.Excludes, e) or   {noi18n}
      not StrKey(o, 'reportDir', P.ReportDir, e) or not StrKey(o, 'cleanMode', cm, e) then   {noi18n}
    begin
      P.Err := e;
      Exit;
    end;
    if cm <> '' then
    begin
      for i := 0 to High(CM_IDS) do
        if SameText(cm, CM_IDS[i]) then
          P.CleanMode := i;
      if P.CleanMode < 0 then
      begin
        P.Err := '"cleanMode" must be risk, quarantine, recycle or delete';   {noi18n}
        Exit;
      end;
    end;
    d := o.Find('quarantineDays');   {noi18n}
    if (d <> nil) and (d.JSONType <> jtNull) then
    begin
      if (d.JSONType <> jtNumber) or (TJSONNumber(d).NumberType = ntFloat) then
      begin
        P.Err := '"quarantineDays" must be an integer';   {noi18n}
        Exit;
      end;
      if d.AsInt64 < 1 then
        P.QuarantineDays := 1
      else if d.AsInt64 > 90 then
        P.QuarantineDays := 90
      else
        P.QuarantineDays := d.AsInteger;
    end;
    d := o.Find('lockSettings');   {noi18n}
    if (d <> nil) and (d.JSONType <> jtNull) then
    begin
      if d.JSONType <> jtBoolean then
      begin
        P.Err := '"lockSettings" must be true or false';   {noi18n}
        Exit;
      end;
      P.LockSettings := d.AsBoolean;
    end;
    Result := True;
  finally
    j.Free;
  end;
end;

procedure ResetPolicy;
begin
  Policy := Default(TPolicy);
  Policy.CleanMode := -1;
  Policy.QuarantineDays := -1;
end;

procedure LoadPolicy;
var
  fn, txt, e: string;
  p: TPolicy;
begin
  ResetPolicy;
  for fn in PolicyPaths do
    if FileExists(fn) then
    begin
      Policy.Path := fn;
      if not ReadText(fn, txt, e) then
      begin
        Policy.Err := e;
        Exit;
      end;
      p := Policy;
      if ParsePolicy(txt, p) then
      begin
        Policy := p;
        Policy.Loaded := True;
      end
      else
      begin
        // lỗi: không áp dụng phần nào – chỉ giữ đường dẫn + lý do
        ResetPolicy;
        Policy.Path := fn;
        Policy.Err := p.Err;
      end;
      Exit;
    end;
end;

function SamePath(const A, B: string): Boolean;
begin
  {$IF DEFINED(WINDOWS) OR DEFINED(DARWIN)}
  Result := SameText(ExcludeTrailingPathDelimiter(A), ExcludeTrailingPathDelimiter(B));
  {$ELSE}
  Result := ExcludeTrailingPathDelimiter(A) = ExcludeTrailingPathDelimiter(B);
  {$ENDIF}
end;

procedure ApplyPolicy(St: TSettings);
var
  x: string;
  i: Integer;
  dup: Boolean;
begin
  if (St = nil) or not Policy.Loaded then
    Exit;
  if Policy.CleanMode >= 0 then
    St.CleanMode := Policy.CleanMode;
  if Policy.QuarantineDays > 0 then
    St.QuarantineDays := Policy.QuarantineDays;
  if St.Excludes <> nil then
    for x in Policy.Excludes do
    begin
      dup := False;
      for i := 0 to St.Excludes.Count - 1 do
        if SamePath(St.Excludes[i], x) then
        begin
          dup := True;
          Break;
        end;
      if not dup then
        St.Excludes.Add(x);
    end;
end;

function InIds(const Id: string; const L: TStringArray): Boolean;
var
  x: string;
begin
  Result := False;
  if Id = '' then
    Exit;
  for x in L do
    if SameText(x, Id) then
      Exit(True);
end;

function PolicyDenies(const RuleId, GroupId: string): Boolean;
begin
  if not Policy.Loaded then
    Exit(False);
  if InIds(RuleId, Policy.Deny) or InIds(GroupId, Policy.Deny) then
    Exit(True);
  Result := (Length(Policy.Allow) > 0) and not (InIds(RuleId, Policy.Allow) or InIds(GroupId, Policy.Allow));
end;

function HostName: string;
begin
  {$IFDEF WINDOWS}
  Result := EnvUtf8('COMPUTERNAME');   {noi18n}
  {$ELSE}
  try
    Result := GetHostName;
  except
    Result := '';
  end;
  {$ENDIF}
  if Result = '' then
    Result := 'unknown';   {noi18n}
end;

function UserName: string;
begin
  {$IFDEF WINDOWS}
  Result := EnvUtf8('USERNAME');   {noi18n}
  {$ELSE}
  Result := EnvUtf8('USER');   {noi18n}
  if Result = '' then
    Result := EnvUtf8('LOGNAME');   {noi18n}
  {$ENDIF}
end;

function Csv(const S: string): string;
begin
  Result := StringReplace(StringReplace(S, #13, ' ', [rfReplaceAll]), #10, ' ', [rfReplaceAll]);
  if (Pos(',', Result) > 0) or (Pos('"', Result) > 0) or (Pos(';', Result) > 0) then
    Result := '"' + StringReplace(Result, '"', '""', [rfReplaceAll]) + '"';
end;

function PolicyReportRun(const R: TRunInfo): Boolean;
const
  HEADER = 'host,user,run id,time,source,files,bytes,freed,quarantined,failed,org';   {noi18n}
var
  dir, fn, line: string;
  fs: TFileStream;
  isNew: Boolean;
  tries: Integer;
begin
  Result := False;
  try
    if not Policy.Loaded or (Policy.ReportDir = '') then
      Exit;
    dir := IncludeTrailingPathDelimiter(Policy.ReportDir);
    // chỉ đường dẫn tuyệt đối (Windows X:\… / \\máy\chia-sẻ\…; Unix /…) – không tạo thư mục tương đối ở thư mục hiện hành
    {$IFDEF WINDOWS}
    if not ((Copy(dir, 2, 2) = ':\') or (Copy(dir, 1, 2) = '\\')) then
    {$ELSE}
    if Copy(dir, 1, 1) <> '/' then
    {$ENDIF}
      Exit;
    if not DirectoryExists(dir) and not ForceDirectories(dir) then
      Exit;
    fn := dir + SafeFileName(HostName, 60) + '.csv';   {noi18n}
    line := Csv(HostName) + ',' + Csv(UserName) + ',' + Csv(R.Id) + ',' +
      FormatDateTime('yyyy-mm-dd hh:nn:ss', R.At) + ',' + Csv(R.Source) + ',' +   {noi18n}
      IntToStr(R.Files) + ',' + IntToStr(R.Bytes) + ',' + IntToStr(R.Freed) + ',' +
      IntToStr(R.Quarantined) + ',' + IntToStr(R.Failed) + ',' + Csv(Policy.Org) + #13#10;
    // nhiều tài khoản cùng máy có thể ghi cùng lúc: khoá ghi, thử lại vài lần
    for tries := 1 to 10 do
    begin
      try
        isNew := not FileExists(fn);
        if isNew then
          fs := TFileStream.Create(fn, fmCreate or fmShareDenyWrite)
        else
          fs := TFileStream.Create(fn, fmOpenReadWrite or fmShareDenyWrite);
        try
          if isNew or (fs.Size = 0) then
          begin
            fs.Size := 0;
            fs.WriteBuffer(PChar(#$EF#$BB#$BF + HEADER + #13#10)^, 3 + Length(HEADER) + 2);
          end
          else
            fs.Seek(0, soEnd);
          fs.WriteBuffer(line[1], Length(line));
        finally
          fs.Free;
        end;
        Exit(True);
      except
        Sleep(200);
      end;
    end;
  except
    Result := False;
  end;
end;

function PolicyTemplate: string;
begin
  Result :=
    '{' + LineEnding +
    '  "version": 1,' + LineEnding +
    '  "org": "Example Co.",' + LineEnding +
    '  "allowRules": [],' + LineEnding +
    '  "denyRules": ["browser", "win.recyclebin"],' + LineEnding +
    '  "cleanMode": "risk",' + LineEnding +
    '  "quarantineDays": 14,' + LineEnding +
    '  "excludes": ["D:\\Projects", "~/work"],' + LineEnding +
    '  "lockSettings": true,' + LineEnding +
    '  "reportDir": "\\\\server\\share\\tck"' + LineEnding +
    '}' + LineEnding;   {noi18n}
end;

function ModeName(M: Integer): string;
begin
  case M of
    CM_BY_RISK: Result := _('Theo mức an toàn (khuyên dùng)');
    CM_QUARANTINE: Result := _('Luôn cách ly trước');
    CM_RECYCLE: Result := _('Vào Thùng rác của hệ điều hành');
    CM_DELETE: Result := _('Xoá hẳn');
  else
    Result := IntToStr(M);
  end;
end;

function JoinIds(const A: TStringArray): string;
var
  x: string;
begin
  Result := '';
  for x in A do
  begin
    if Result <> '' then
      Result := Result + ', ';
    Result := Result + x;
  end;
end;

function PolicySummary: string;
var
  L: TStringList;
begin
  if not Policy.Loaded then
  begin
    if Policy.Err <> '' then
      Result := Format(_('Tệp chính sách lỗi, không áp dụng: %s'), [Policy.Path]) + LineEnding + Policy.Err
    else
      Result := _('Không có chính sách của tổ chức.');
    Exit;
  end;
  L := TStringList.Create;
  try
    L.Add(Format(_('Chính sách của tổ chức: %s'), [Policy.Org]));
    L.Add(Format(_('Tệp chính sách: %s'), [Policy.Path]));
    if Length(Policy.Allow) > 0 then
      L.Add(Format(_('Chỉ cho dọn: %s'), [JoinIds(Policy.Allow)]));
    if Length(Policy.Deny) > 0 then
      L.Add(Format(_('Không cho dọn: %s'), [JoinIds(Policy.Deny)]));
    if Policy.CleanMode >= 0 then
      L.Add(Format(_('Cách dọn: %s'), [ModeName(Policy.CleanMode)]));
    if Policy.QuarantineDays > 0 then
      L.Add(Format(_('Giữ trong cách ly: %d ngày'), [Policy.QuarantineDays]));
    if Length(Policy.Excludes) > 0 then
      L.Add(Format(_('Loại trừ thêm: %d thư mục'), [Length(Policy.Excludes)]));
    if Policy.LockSettings then
      L.Add(_('Cài đặt dọn dẹp do bộ phận IT khoá.'));
    if Policy.ReportDir <> '' then
      L.Add(Format(_('Gửi báo cáo mỗi lần dọn về: %s'), [Policy.ReportDir]));
    Result := TrimRight(L.Text);
  finally
    L.Free;
  end;
end;

initialization
  ResetPolicy;

end.
