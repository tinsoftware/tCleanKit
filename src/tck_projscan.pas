unit tck_projscan;

{ AI & Lập trình › Dự án ít dùng: tìm thư mục DỰNG LẠI ĐƯỢC của dự án lập trình (node_modules, .venv, target, build, obj, Pods…) trong
  thư mục người dùng chọn. Chỉ nhận khi có tệp đánh dấu bên cạnh (VD node_modules cạnh package.json – bộ quy tắc data/devjunk.json,
  dùng chung với bản web "Quét thư mục"), tính lần sửa gần nhất của dự án (bỏ qua chính các thư mục đó) để đánh dấu dự án ít dùng.
  Quét CHỈ ĐỌC, không đi theo symlink / junction; dọn = ProjToResult → quy tắc nội bộ DEVJUNK_RULE qua tck_clean (vào cách ly). }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, tck_scan;

type
  TDevRule = record
    Id, TypeName, NameVi, NameEn, HowVi, HowEn, Cmd: string;
    Names, Parent, ParentExt, SelfHas: TStringArray;
    Risk: Integer;
  end;
  TDevRules = array of TDevRule;

  TProjArt = record
    Path: string;                // thư mục dựng lại được (đường dẫn đầy đủ)
    Rule: Integer;               // chỉ số trong DevRules
    Bytes: Int64;
    Files: Integer;
  end;
  TProject = record
    Root: string;                // thư mục dự án (cha của các thư mục dựng lại được)
    Types: string;               // "Node.js, Python"
    Bytes: Int64;
    Last: TDateTime;             // lần sửa gần nhất của tệp trong dự án (ngoài các thư mục dựng lại được); 0 = không có tệp
    Stale: Boolean;              // lâu không đụng tới (Last cũ hơn StaleDays)
    Arts: array of TProjArt;
  end;
  TProjects = array of TProject;
  TProjScanCur = procedure(const Cur: string) of object;

{ bộ quy tắc: DataDir/devjunk.json (nếu có) ưu tiên, không thì bản nhúng DEVJUNK_JSON }
function DevRules: TDevRules;
function DevStaleDays: Integer;
function DevRuleName(const R: TDevRule): string;
function DevRuleHow(const R: TDevRule): string;
{ quét Root (chỉ đọc). StaleDays <= 0 → theo devjunk.json. Kết quả: dự án ít dùng trước, rồi theo dung lượng. }
function ProjScan(const Root: string; StaleDays: Integer; Cancel: PBoolean; OnCur: TProjScanCur): TProjects;
{ các thư mục đã chọn (Sel[k] theo thứ tự dự án → thư mục) → một kết quả của quy tắc nội bộ DEVJUNK_RULE để tck_clean dọn }
function ProjToResult(const P: TProjects; const Sel: array of Boolean): TRuleResult;
{ số thư mục (tổng mọi dự án) – độ dài mảng Sel }
function ProjArtCount(const P: TProjects): Integer;

implementation

uses
  StrUtils, fpjson, jsonparser, tck_sys, tck_i18n, tck_assets, tck_rules, tck_relocate, tck_model;

var
  GRules: TDevRules;
  GLoaded: Boolean;
  GStale: Integer = 90;
  GSkip: TStringArray;

function JsonText: string;
var
  rs: TStream;
  ss: TStringStream;
  fn: string;
begin
  Result := '';
  fn := IncludeTrailingPathDelimiter(DataDir) + 'devjunk.json';   {noi18n}
  ss := TStringStream.Create('');
  try
    if FileExists(fn) then
      try
        ss.LoadFromFile(fn);
        Result := ss.DataString;
      except
        Result := '';
      end;
    if Result = '' then
    begin
      rs := ResStream('DEVJUNK_JSON');   {noi18n}
      if rs <> nil then
        try
          ss.Size := 0;
          ss.CopyFrom(rs, 0);
          Result := ss.DataString;
        finally
          rs.Free;
        end;
    end;
  finally
    ss.Free;
  end;
end;

function StrArr(O: TJSONObject; const Key: string): TStringArray;
var
  a: TJSONArray;
  i: Integer;
begin
  Result := nil;
  if (O = nil) or not (O.Find(Key) is TJSONArray) then
    Exit;
  a := TJSONArray(O.Find(Key));
  SetLength(Result, a.Count);
  for i := 0 to a.Count - 1 do
    Result[i] := a.Strings[i];
end;

procedure Load;
var
  j: TJSONData;
  o, ro, mo: TJSONObject;
  a: TJSONArray;
  i: Integer;
  r: TDevRule;
begin
  if GLoaded then
    Exit;
  GLoaded := True;
  GRules := nil;
  GSkip := nil;
  try
    j := GetJSON(JsonText);
  except
    Exit;
  end;
  try
    if not (j is TJSONObject) then
      Exit;
    o := TJSONObject(j);
    GStale := o.Get('staleDays', 90);
    GSkip := StrArr(o, 'skip');
    if not (o.Find('dirs') is TJSONArray) then
      Exit;
    a := TJSONArray(o.Find('dirs'));
    for i := 0 to a.Count - 1 do
    begin
      if not (a.Items[i] is TJSONObject) then
        Continue;
      ro := a.Objects[i];
      r := Default(TDevRule);
      r.Id := ro.Get('id', '');
      r.TypeName := ro.Get('type', '');
      r.NameVi := ro.Get('vi', '');
      r.NameEn := ro.Get('en', '');
      r.HowVi := ro.Get('how_vi', '');
      r.HowEn := ro.Get('how_en', '');
      r.Cmd := ro.Get('cmd', '');
      r.Risk := ro.Get('risk', 1);
      r.Names := StrArr(ro, 'names');
      mo := nil;
      if ro.Find('mark') is TJSONObject then
        mo := TJSONObject(ro.Find('mark'));
      r.Parent := StrArr(mo, 'parent');
      r.ParentExt := StrArr(mo, 'parentExt');
      r.SelfHas := StrArr(mo, 'self');
      if (r.Id <> '') and (Length(r.Names) > 0) then
      begin
        SetLength(GRules, Length(GRules) + 1);
        GRules[High(GRules)] := r;
      end;
    end;
  finally
    j.Free;
  end;
end;

function DevRules: TDevRules;
begin
  Load;
  Result := GRules;
end;

function DevStaleDays: Integer;
begin
  Load;
  Result := GStale;
end;

function DevRuleName(const R: TDevRule): string;
begin
  if (CurLang = 'en') and (R.NameEn <> '') then   {noi18n}
    Result := R.NameEn
  else
    Result := R.NameVi;
end;

function DevRuleHow(const R: TDevRule): string;
begin
  if (CurLang = 'en') and (R.HowEn <> '') then   {noi18n}
    Result := R.HowEn
  else
    Result := R.HowVi;
end;

function SameName(const A, B: string): Boolean;
begin
  {$IF defined(WINDOWS) or defined(DARWIN)}
  Result := SameText(A, B);
  {$ELSE}
  Result := A = B;
  {$ENDIF}
end;

function InList(const N: string; const L: TStringArray): Boolean;
var
  x: string;
begin
  for x in L do
    if SameName(N, x) then
      Exit(True);
  Result := False;
end;

function HasExt(Names: TStrings; const Exts: TStringArray): Boolean;
var
  i: Integer;
  e: string;
begin
  for i := 0 to Names.Count - 1 do
    for e in Exts do
      if (Length(Names[i]) > Length(e)) and SameText(Copy(Names[i], Length(Names[i]) - Length(e) + 1, MaxInt), e) then
        Exit(True);
  Result := False;
end;

function HasName(Names: TStrings; const L: TStringArray): Boolean;
var
  i: Integer;
begin
  for i := 0 to Names.Count - 1 do
    if InList(Names[i], L) then
      Exit(True);
  Result := False;
end;

{ tên mục con trực tiếp (tệp + thư mục, không kể liên kết) }
procedure ListNames(const D: string; L: TStrings);
var
  sr: TSearchRec;
begin
  L.Clear;
  if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile or faDirectory or faSymLink{%H-}, sr) = 0 then
  begin
    repeat
      if (sr.Name <> '.') and (sr.Name <> '..') then
        L.Add(sr.Name);
    until FindNext(sr) <> 0;
    SysUtils.FindClose(sr);
  end;
end;

procedure MeasureDir(const D: string; var Bytes: Int64; var Files: Integer; Depth: Integer; Cancel: PBoolean);
var
  sr: TSearchRec;
begin
  if (Depth > 64) or ((Cancel <> nil) and Cancel^) then
    Exit;
  if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile or faDirectory or faSymLink{%H-}, sr) = 0 then
  begin
    repeat
      if (sr.Name = '.') or (sr.Name = '..') or (sr.Name = '.tck-quarantine') or IsLinkEntry(sr.Attr) then
        Continue;
      if (sr.Attr and faDirectory) <> 0 then
        MeasureDir(IncludeTrailingPathDelimiter(D) + sr.Name, Bytes, Files, Depth + 1, Cancel)
      else
      begin
        Inc(Bytes, sr.Size);
        Inc(Files);
      end;
    until FindNext(sr) <> 0;
    SysUtils.FindClose(sr);
  end;
end;

{ thư mục không xét bên trong: kho mã (.git…) và thư mục dữ liệu ứng dụng / bộ nhớ đệm dùng chung (đã có ở thẻ khác) }
function SkipDir(const N: string): Boolean;
const
  HEAVY: array[0..13] of string = ('AppData', 'Library', '.cache', '.local', '.npm', '.cargo', '.rustup', '.gradle', '.m2',
    '.nuget', '.ollama', '.android', '$Recycle.Bin', 'System Volume Information');   {noi18n}
var
  x: string;
begin
  if InList(N, GSkip) then
    Exit(True);
  for x in HEAVY do
    if SameText(N, x) then
      Exit(True);
  Result := False;
end;

function ProjScan(const Root: string; StaleDays: Integer; Cancel: PBoolean; OnCur: TProjScanCur): TProjects;
var
  projs: TProjects;
  limit: TDateTime;

  function ProjOf(const D: string): Integer;
  var
    i: Integer;
  begin
    for i := 0 to High(projs) do
      if projs[i].Root = D then
        Exit(i);
    SetLength(projs, Length(projs) + 1);
    Result := High(projs);
    projs[Result] := Default(TProject);
    projs[Result].Root := D;
  end;

  { trả về lần sửa gần nhất của tệp trong cây D (ngoài thư mục dựng lại được / bỏ qua) }
  function Walk(const D: string; Depth: Integer): TDateTime;
  var
    sr: TSearchRec;
    kids, own: TStringList;
    dirs: TStringList;
    i, k, p: Integer;
    sub, n: string;
    t: TDateTime;
    a: TProjArt;
    rules: TDevRules;
    hit: Boolean;
  begin
    Result := 0;
    if (Depth > 24) or ((Cancel <> nil) and Cancel^) then
      Exit;
    if Assigned(OnCur) then
      OnCur(D);
    kids := TStringList.Create;
    dirs := TStringList.Create;
    own := TStringList.Create;
    try
      if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile or faDirectory or faSymLink{%H-}, sr) = 0 then
      begin
        repeat
          if (sr.Name = '.') or (sr.Name = '..') or (sr.Name = '.tck-quarantine') then
            Continue;
          kids.Add(sr.Name);
          if IsLinkEntry(sr.Attr) then
            Continue;
          if (sr.Attr and faDirectory) <> 0 then
            dirs.Add(sr.Name)
          else
          begin
            t := FileDateToDateTime(sr.Time);
            if t > Result then
              Result := t;
          end;
        until FindNext(sr) <> 0;
        SysUtils.FindClose(sr);
      end;
      rules := DevRules;
      p := -1;
      for i := 0 to dirs.Count - 1 do
      begin
        if (Cancel <> nil) and Cancel^ then
          Break;
        n := dirs[i];
        sub := IncludeTrailingPathDelimiter(D) + n;
        hit := False;
        for k := 0 to High(rules) do
        begin
          if not InList(n, rules[k].Names) then
            Continue;
          if (Length(rules[k].Parent) = 0) and (Length(rules[k].ParentExt) = 0) and (Length(rules[k].SelfHas) = 0) then
            hit := True
          else
          begin
            hit := HasName(kids, rules[k].Parent) or ((Length(rules[k].ParentExt) > 0) and HasExt(kids, rules[k].ParentExt));
            if not hit and (Length(rules[k].SelfHas) > 0) then
            begin
              ListNames(sub, own);
              hit := HasName(own, rules[k].SelfHas);
            end;
          end;
          if hit then
          begin
            a := Default(TProjArt);
            a.Path := sub;
            a.Rule := k;
            MeasureDir(sub, a.Bytes, a.Files, 0, Cancel);
            if p < 0 then
              p := ProjOf(D);
            SetLength(projs[p].Arts, Length(projs[p].Arts) + 1);
            projs[p].Arts[High(projs[p].Arts)] := a;
            Break;
          end;
        end;
        if hit or SkipDir(n) then
          Continue;
        t := Walk(sub, Depth + 1);
        if t > Result then
          Result := t;
      end;
      if p >= 0 then
        projs[p].Last := Result;
    finally
      kids.Free;
      dirs.Free;
      own.Free;
    end;
  end;

var
  i, j, k: Integer;
  tmp: TProject;
  rules: TDevRules;
  better: Boolean;
  start: string;
begin
  projs := nil;
  if StaleDays <= 0 then
    StaleDays := DevStaleDays;
  limit := Now - StaleDays;
  start := ExcludeTrailingPathDelimiter(Root);
  if (start = '') or (start[Length(start)] = ':') then
    start := Root;   // gốc ổ ("C:\", "/") giữ nguyên dấu phân cách
  Walk(start, 0);
  rules := DevRules;
  for i := 0 to High(projs) do
  begin
    projs[i].Bytes := 0;
    projs[i].Types := '';
    for j := 0 to High(projs[i].Arts) do
    begin
      Inc(projs[i].Bytes, projs[i].Arts[j].Bytes);
      if Pos(rules[projs[i].Arts[j].Rule].TypeName, projs[i].Types) = 0 then
        projs[i].Types := projs[i].Types + IfThen(projs[i].Types <> '', ', ', '') + rules[projs[i].Arts[j].Rule].TypeName;
    end;
    projs[i].Stale := (projs[i].Last > 0) and (projs[i].Last < limit);
  end;
  // ít dùng trước, rồi lớn trước
  for i := 0 to High(projs) - 1 do
    for k := i + 1 to High(projs) do
    begin
      better := (projs[k].Stale and not projs[i].Stale) or
        ((projs[k].Stale = projs[i].Stale) and (projs[k].Bytes > projs[i].Bytes));
      if better then
      begin
        tmp := projs[i];
        projs[i] := projs[k];
        projs[k] := tmp;
      end;
    end;
  Result := projs;
end;

function ProjArtCount(const P: TProjects): Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to High(P) do
    Inc(Result, Length(P[i].Arts));
end;

function ProjToResult(const P: TProjects; const Sel: array of Boolean): TRuleResult;

  procedure Walk(const D: string; Depth: Integer);
  var
    sr: TSearchRec;
  begin
    if Depth > 64 then
      Exit;
    if FindFirst(IncludeTrailingPathDelimiter(D) + '*', faAnyFile or faDirectory or faSymLink{%H-}, sr) = 0 then
    begin
      repeat
        if (sr.Name = '.') or (sr.Name = '..') or (sr.Name = '.tck-quarantine') or IsLinkEntry(sr.Attr) or
          IsExcluded(IncludeTrailingPathDelimiter(D) + sr.Name, Store.Settings.Excludes) then
          Continue;   // không đi theo liên kết, tôn trọng danh sách loại trừ
        if (sr.Attr and faDirectory) <> 0 then
          Walk(IncludeTrailingPathDelimiter(D) + sr.Name, Depth + 1)
        else
          Result.AddFile(IncludeTrailingPathDelimiter(D) + sr.Name, sr.Size);
      until FindNext(sr) <> 0;
      SysUtils.FindClose(sr);
    end;
  end;

var
  i, j, k: Integer;
begin
  Result := TRuleResult.Create(RuleIndex(DEVJUNK_RULE));
  k := 0;
  for i := 0 to High(P) do
    for j := 0 to High(P[i].Arts) do
    begin
      if (k <= High(Sel)) and Sel[k] and DirectoryExists(P[i].Arts[j].Path) and
        not ProtectedPath(P[i].Arts[j].Path, True) then
      begin
        SetLength(Result.Bases, Length(Result.Bases) + 1);
        Result.Bases[High(Result.Bases)] := P[i].Arts[j].Path;
        Walk(P[i].Arts[j].Path, 0);
      end;
      Inc(k);
    end;
  Result.Available := Result.Count > 0;
  Result.Selected := True;
end;

end.
