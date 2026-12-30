{ tCleanKit – quét rác theo bộ quy tắc (tck_rules): liệt kê tệp khớp quy tắc, cộng dung lượng, phát hiện ứng dụng đang
  chạy, quyền quản trị. Không xoá gì (việc xoá ở tck_clean). Không đi vào junction / symlink. Không phụ thuộc LCL.
  Luồng nền TScanThread: giao diện hỏi Progress / Finished theo đồng hồ (không gọi ngược vào giao diện). }
unit tck_scan;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, SyncObjs, tck_rules;

type
  TIntegerArray = array of Integer;

  TRuleResult = class
  public
    RuleIdx: Integer;
    Bases: TStringArray;         // thư mục gốc có thật
    Files: TStringList;          // đường dẫn đầy đủ từng tệp sẽ dọn
    Sizes: array of Int64;       // song song với Files
    Bytes: Int64;                // -1 = không đo được (lệnh)
    Count: Integer;
    Running: string;             // tiến trình cần đóng đang chạy (cách nhau ", ")
    NeedAdmin: Boolean;          // quy tắc cần quyền quản trị mà app chưa có
    Available: Boolean;          // có thứ để dọn / báo (thư mục tồn tại, lệnh có trên máy)
    Note: string;                // ghi chú (VD lệnh không có, đọc lỗi N thư mục)
    Denied: Integer;             // số thư mục không đọc được
    Selected: Boolean;           // người dùng chọn dọn
    constructor Create(AIdx: Integer);
    destructor Destroy; override;
    procedure AddFile(const P: string; Sz: Int64);
    function Rule: TRule;
  end;
  TRuleResults = array of TRuleResult;

  TScanOptions = record
    Excludes: TStrings;          // đường dẫn loại trừ (tiền tố) – không quét, không dọn
    MaxFilesPerRule: Integer;    // 0 = không giới hạn (danh sách tệp giữ trong bộ nhớ)
  end;

  { TScanJob – quét tuần tự các quy tắc }
  TScanJob = class
  private
    FCancel: Boolean;
    FCs: SyncObjs.TCriticalSection;
    FCur: string;
    FFiles: Int64;
    FBytes: Int64;
    FDone, FTotal: Integer;
    procedure Walk(R: TRuleResult; const Dir: string; Depth: Integer; const Opt: TScanOptions);
    procedure ScanFiles(R: TRuleResult; const Opt: TScanOptions);
    procedure ScanZalo(R: TRuleResult; Media: Boolean; const Opt: TScanOptions);
    procedure ScanOllama(R: TRuleResult);
    procedure ScanDocker(R: TRuleResult);
    procedure ScanRecycle(R: TRuleResult);
    procedure ScanCommand(R: TRuleResult);
  public
    Results: TRuleResults;
    constructor Create;
    destructor Destroy; override;
    procedure Run(const Idx: array of Integer; const Opt: TScanOptions);
    procedure Cancel;
    function ScanOne(Idx: Integer; const Opt: TScanOptions): TRuleResult;
    { tiến độ (đọc được từ luồng khác) }
    procedure Progress(out Cur: string; out Files, Bytes: Int64; out Done, Total: Integer);
    property Cancelled: Boolean read FCancel;
  end;

  TScanThread = class(TThread)
  private
    FIdx: array of Integer;
    FOpt: TScanOptions;
    FExcl: TStringList;
  protected
    procedure Execute; override;
  public
    Job: TScanJob;
    Done: Boolean;
    constructor Create(const Idx: array of Integer; Excludes: TStrings);
    destructor Destroy; override;
  end;

{ quy tắc dùng được trên máy này (đúng hệ điều hành; quy tắc Pro vẫn liệt kê) }
function ApplicableRules: TStringArray;
function ApplicableIdx: TIntegerArray;
procedure FreeResults(var A: TRuleResults);
function TotalBytes(const A: TRuleResults; OnlySelected: Boolean): Int64;
function TotalFiles(const A: TRuleResults; OnlySelected: Boolean): Int64;
function IsExcluded(const P: string; Excludes: TStrings): Boolean;
{ tiến trình đang chạy (theo tên tệp, không phân biệt hoa thường) }
function ProcessRunning(const Name: string): Boolean;
function RunningOf(const Names: TStringArray): string;
{ app đang chạy với quyền quản trị (Windows) / root (Linux, macOS) }
function IsElevated: Boolean;
{ "1.5GB" / "512MB" / "12.3kB" / "0B" (docker) → byte }
function ParseHumanSize(const S: string): Int64;
{ quy tắc kiểu lệnh: đường dẫn exe ('' = không có trên máy) và tham số }
function RuleCmdExe(const R: TRule): string;
function RuleCmdArgs(const R: TRule): TStringArray;

{ tệp hai quy tắc cùng nhận thuộc quy tắc có thư mục gốc dài nhất chứa nó (riêng nhất) – bỏ khỏi quy tắc kia }
procedure DedupResults(const Res: TRuleResults);

implementation

uses
  {$IFDEF WINDOWS}Windows, JwaTlHelp32, ShellApi,{$ENDIF}
  {$IFDEF UNIX}BaseUnix,{$ENDIF}
  StrUtils, Math, DateUtils, fpjson, jsonparser, tck_sys, tck_i18n, tck_policy;

{ ---------- TRuleResult ---------- }

constructor TRuleResult.Create(AIdx: Integer);
begin
  RuleIdx := AIdx;
  Files := TStringList.Create;
  Bytes := 0;
  Selected := (AIdx >= 0) and Rules[AIdx].DefaultOn;
end;

destructor TRuleResult.Destroy;
begin
  Files.Free;
  inherited Destroy;
end;

procedure TRuleResult.AddFile(const P: string; Sz: Int64);
begin
  Files.Add(P);
  if Length(Sizes) <= Files.Count then
    SetLength(Sizes, Max(64, Length(Sizes) * 2));
  Sizes[Files.Count - 1] := Sz;
  Inc(Bytes, Sz);
  Inc(Count);
end;

function TRuleResult.Rule: TRule;
begin
  Result := Rules[RuleIdx];
end;

procedure FreeResults(var A: TRuleResults);
var
  i: Integer;
begin
  for i := 0 to High(A) do
    A[i].Free;
  A := nil;
end;

function TotalBytes(const A: TRuleResults; OnlySelected: Boolean): Int64;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to High(A) do
    if (A[i] <> nil) and (A[i].Bytes > 0) and (A[i].Rule.Kind <> rkReport) and
      ((not OnlySelected) or A[i].Selected) then
      Inc(Result, A[i].Bytes);
end;

function TotalFiles(const A: TRuleResults; OnlySelected: Boolean): Int64;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to High(A) do
    if (A[i] <> nil) and (A[i].Rule.Kind <> rkReport) and ((not OnlySelected) or A[i].Selected) then
      Inc(Result, A[i].Count);
end;

function ApplicableIdx: TIntegerArray;
var
  i: Integer;
begin
  Result := nil;
  for i := 0 to High(Rules) do
    if RuleForThisOs(Rules[i]) and not PolicyDenies(Rules[i].Id, Rules[i].Group) then
    begin
      SetLength(Result, Length(Result) + 1);
      Result[High(Result)] := i;
    end;
end;

function ApplicableRules: TStringArray;
var
  a: TIntegerArray;
  i: Integer;
begin
  a := ApplicableIdx;
  SetLength(Result, Length(a));
  for i := 0 to High(a) do
    Result[i] := Rules[a[i]].Id;
end;

function NormPath(const P: string): string;
begin
  Result := IncludeTrailingPathDelimiter(P);
  {$IFDEF WINDOWS}
  Result := LowerCase(Result);
  {$ENDIF}
end;

var
  GExclKey: string = #0;            // Excludes.Text lần mở rộng gần nhất
  GExclNorm: TStringList = nil;     // tiền tố đã chuẩn hoá (đã mở rộng ~ / %BIEN% / %ALLUSERS%)
  GExclCs: SyncObjs.TCriticalSection = nil;

function IsExcluded(const P: string; Excludes: TStrings): Boolean;
var
  i: Integer;
  np, t, e: string;
begin
  Result := False;
  if (Excludes = nil) or (Excludes.Count = 0) then
    Exit;
  np := NormPath(P);
  GExclCs.Enter;
  try
    // mở rộng một lần cho mỗi danh sách loại trừ (không gọi ExpandRulePath / UserProfiles cho từng tệp)
    if Excludes.Text <> GExclKey then
    begin
      GExclKey := Excludes.Text;
      GExclNorm.Clear;
      for i := 0 to Excludes.Count - 1 do
      begin
        t := Trim(Excludes[i]);
        if t = '' then
          Continue;
        GExclNorm.Add(NormPath(t));
        if (Pos('%', t) > 0) or (Pos('~', t) = 1) then
          for e in ExpandRulePath(t) do
            GExclNorm.Add(NormPath(e));
      end;
    end;
    for i := 0 to GExclNorm.Count - 1 do
      if AnsiStartsStr(GExclNorm[i], np) then
        Exit(True);
  finally
    GExclCs.Leave;
  end;
end;

{ ---------- tiến trình, quyền ---------- }

var
  ProcCache: TStringList = nil;
  ProcCacheAt: TDateTime = 0;
  ProcCs: SyncObjs.TCriticalSection = nil;

procedure RefreshProcs;
{$IFDEF WINDOWS}
var
  h: THandle;
  pe: TProcessEntry32W;
{$ENDIF}
{$IFDEF UNIX}
var
  sr: TSearchRec;
  s: string;
  sl: TStringList;
{$ENDIF}
begin
  if ProcCache = nil then
  begin
    ProcCache := TStringList.Create;
    ProcCache.Sorted := True;
    ProcCache.Duplicates := dupIgnore;
    ProcCache.CaseSensitive := False;
  end;
  ProcCache.Clear;
  {$IFDEF WINDOWS}
  h := CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
  if h <> INVALID_HANDLE_VALUE then
  begin
    pe.dwSize := SizeOf(pe);
    if Process32FirstW(h, pe) then
      repeat
        ProcCache.Add(UTF8Encode(WideString(pe.szExeFile)));
      until not Process32NextW(h, pe);
    CloseHandle(h);
  end;
  {$ENDIF}
  {$IFDEF UNIX}
  {$IFDEF DARWIN}
  if RunCapture('/bin/ps', ['-axco', 'comm'], s, 5000) = 0 then
  begin
    sl := TStringList.Create;
    try
      sl.Text := s;
      ProcCache.AddStrings(sl);
    finally
      sl.Free;
    end;
  end;
  {$ELSE}
  if FindFirst('/proc/*', faDirectory, sr) = 0 then
  begin
    repeat
      if (sr.Name <> '') and (sr.Name[1] in ['0'..'9']) then
      begin
        sl := TStringList.Create;
        try
          try
            sl.LoadFromFile('/proc/' + sr.Name + '/comm');
            if sl.Count > 0 then
              ProcCache.Add(Trim(sl[0]));
          except
          end;
        finally
          sl.Free;
        end;
      end;
    until FindNext(sr) <> 0;
    SysUtils.FindClose(sr);
  end;
  {$ENDIF}
  {$ENDIF}
  ProcCacheAt := Now;
end;

function ProcessRunning(const Name: string): Boolean;
var
  n: string;
begin
  ProcCs.Enter;   // tạo ở initialization – luồng quét và giao diện cùng gọi
  try
    if (ProcCache = nil) or (SecondsBetween(Now, ProcCacheAt) > 3) then
      RefreshProcs;
    n := Name;
    Result := ProcCache.IndexOf(n) >= 0;
    {$IFDEF UNIX}
    // /proc/*/comm giữ tối đa 15 ký tự
    if (not Result) and (Length(n) > 15) then
      Result := ProcCache.IndexOf(Copy(n, 1, 15)) >= 0;
    {$ENDIF}
  finally
    ProcCs.Leave;
  end;
end;

function RunningOf(const Names: TStringArray): string;
var
  n: string;
begin
  Result := '';
  for n in Names do
    if ProcessRunning(n) then
      Result := Result + IfThen(Result <> '', ', ', '') + n;
end;

{$IFDEF WINDOWS}
function IsUserAnAdmin: BOOL; stdcall; external 'shell32.dll';
{$ENDIF}

function IsElevated: Boolean;
begin
  {$IFDEF WINDOWS}
  Result := IsUserAnAdmin;
  {$ELSE}
  Result := fpGetEUid = 0;
  {$ENDIF}
end;

function ParseHumanSize(const S: string): Int64;
var
  t, num, unt: string;
  i: Integer;
  v: Double;
  fs: TFormatSettings;
begin
  Result := 0;
  t := Trim(S);
  i := Pos(' ', t);
  if i > 0 then
    t := Copy(t, 1, i - 1);
  num := '';
  i := 1;
  while (i <= Length(t)) and (t[i] in ['0'..'9', '.', ',']) do
  begin
    num := num + t[i];
    Inc(i);
  end;
  unt := UpperCase(Copy(t, i, MaxInt));
  fs := DefaultFormatSettings;
  fs.DecimalSeparator := '.';
  v := StrToFloatDef(StringReplace(num, ',', '.', []), 0, fs);
  if unt = 'KB' then v := v * 1000
  else if unt = 'KIB' then v := v * 1024
  else if unt = 'MB' then v := v * 1000 * 1000
  else if unt = 'MIB' then v := v * 1024 * 1024
  else if unt = 'GB' then v := v * 1000 * 1000 * 1000
  else if unt = 'GIB' then v := v * 1024 * 1024 * 1024
  else if unt = 'TB' then v := v * 1e12
  else if (unt = 'G') then v := v * 1024 * 1024 * 1024
  else if (unt = 'M') then v := v * 1024 * 1024;
  Result := Round(v);
end;

{ ---------- TScanJob ---------- }

constructor TScanJob.Create;
begin
  FCs := SyncObjs.TCriticalSection.Create;
end;

destructor TScanJob.Destroy;
begin
  FreeResults(Results);
  FCs.Free;
  inherited Destroy;
end;

procedure TScanJob.Cancel;
begin
  FCancel := True;
end;

procedure TScanJob.Progress(out Cur: string; out Files, Bytes: Int64; out Done, Total: Integer);
begin
  FCs.Enter;
  try
    Cur := FCur;
    Files := FFiles;
    Bytes := FBytes;
    Done := FDone;
    Total := FTotal;
  finally
    FCs.Leave;
  end;
end;

procedure TScanJob.Walk(R: TRuleResult; const Dir: string; Depth: Integer; const Opt: TScanOptions);
var
  sr: TSearchRec;
  p: string;
  rl: TRule;
  lim: TDateTime;
begin
  if FCancel or (Depth > 64) then
    Exit;
  if IsExcluded(Dir, Opt.Excludes) then
    Exit;
  rl := Rules[R.RuleIdx];
  if rl.MinAge > 0 then
    lim := Now - rl.MinAge
  else
    lim := MaxDateTime;
  if FindFirst(IncludeTrailingPathDelimiter(Dir) + '*', faAnyFile or faSymLink{%H-}, sr) <> 0 then
  begin
    if not DirectoryExists(Dir) then
      Exit;
    Inc(R.Denied);
    Exit;
  end;
  try
    repeat
      if FCancel then
        Break;
      if (sr.Name = '.') or (sr.Name = '..') or (sr.Name = '.tck-quarantine') then
        Continue;
      p := IncludeTrailingPathDelimiter(Dir) + sr.Name;
      if sr.Attr and faSymLink <> 0 then
        Continue;   // junction / symlink: không đi theo, không xoá
      if sr.Attr and faDirectory <> 0 then
      begin
        if rl.Recurse then
          Walk(R, p, Depth + 1, Opt);
      end
      else if MatchMasks(sr.Name, rl.Masks) and (FileDateToDateTime(sr.Time) <= lim) and
        not IsExcluded(p, Opt.Excludes) then
      begin
        if (Opt.MaxFilesPerRule = 0) or (R.Files.Count < Opt.MaxFilesPerRule) then
          R.AddFile(p, sr.Size)
        else
        begin
          Inc(R.Bytes, sr.Size);
          Inc(R.Count);
        end;
        FCs.Enter;
        Inc(FFiles);
        Inc(FBytes, sr.Size);
        FCs.Leave;
      end;
    until FindNext(sr) <> 0;
  finally
    SysUtils.FindClose(sr);
  end;
end;

procedure TScanJob.ScanFiles(R: TRuleResult; const Opt: TScanOptions);
var
  b: string;
  sr: TSearchRec;
  rl: TRule;
begin
  rl := Rules[R.RuleIdx];
  R.Bases := RulePaths(rl);
  for b in R.Bases do
  begin
    if FCancel then
      Exit;
    if FileExists(b) and not DirectoryExists(b) then
    begin
      // đường dẫn trỏ thẳng vào một tệp (VD MEMORY.DMP)
      if (FindFirst(b, faAnyFile, sr) = 0) then
      begin
        if MatchMasks(sr.Name, rl.Masks) and not IsExcluded(b, Opt.Excludes) and
          ((rl.MinAge <= 0) or (FileDateToDateTime(sr.Time) < Now - rl.MinAge)) then
          R.AddFile(b, sr.Size);
        SysUtils.FindClose(sr);
      end;
    end
    else
      Walk(R, b, 0, Opt);
  end;
  R.Available := Length(R.Bases) > 0;
end;

const
  ZALO_CACHE_DIRS: array[0..13] of string = ('cache', 'caches', 'code cache', 'gpucache', 'cache_data', 'logs', 'log',
    'temp', 'tmp', 'thumb', 'thumbs', 'thumbnail', 'crashpad', 'crashes');   {noi18n}
  ZALO_MEDIA_DIRS: array[0..8] of string = ('pictures', 'picture', 'images', 'image', 'videos', 'video', 'files',
    'file', 'zalo received files');   {noi18n}

function SegIn(const RelPath: string; const Names: array of string): Boolean;
var
  seg, n: string;
begin
  Result := False;
  for seg in RelPath.Split([PathDelim]) do
    for n in Names do
      if LowerCase(seg) = n then
        Exit(True);
end;

procedure TScanJob.ScanZalo(R: TRuleResult; Media: Boolean; const Opt: TScanOptions);
var
  tmp: TRuleResult;
  i: Integer;
  b, rel: string;
  isMedia, isCache: Boolean;
begin
  // quét toàn bộ thư mục Zalo, rồi chỉ giữ tệp nằm trong thư mục con đúng loại (bộ nhớ đệm / ảnh-video-tệp)
  tmp := TRuleResult.Create(R.RuleIdx);
  try
    ScanFiles(tmp, Opt);
    R.Bases := tmp.Bases;
    R.Available := tmp.Available;
    R.Denied := tmp.Denied;
    for i := 0 to tmp.Files.Count - 1 do
    begin
      rel := tmp.Files[i];
      for b in tmp.Bases do
        if AnsiStartsText(IncludeTrailingPathDelimiter(b), rel) then
        begin
          rel := Copy(rel, Length(IncludeTrailingPathDelimiter(b)) + 1, MaxInt);
          // base chính là "Zalo Received Files" → mọi tệp là tệp đã nhận
          if SameText(ExtractFileName(ExcludeTrailingPathDelimiter(b)), 'Zalo Received Files') or
            (Pos('received', LowerCase(ExtractFileName(ExcludeTrailingPathDelimiter(b)))) > 0) or
            (Pos('download', LowerCase(ExtractFileName(ExcludeTrailingPathDelimiter(b)))) > 0) then   {noi18n}
            rel := 'zalo received files' + PathDelim + rel;   {noi18n}
          Break;
        end;
      isCache := SegIn(ExtractFilePath(rel), ZALO_CACHE_DIRS);
      isMedia := (not isCache) and SegIn(ExtractFilePath(rel), ZALO_MEDIA_DIRS);
      if (Media and isMedia) or ((not Media) and isCache) then
        R.AddFile(tmp.Files[i], tmp.Sizes[i]);
    end;
  finally
    tmp.Free;
  end;
end;

{ đọc digest từ mọi manifest Ollama; N = số manifest đọc được, Bad = số tệp không đọc / không phân tích được }
procedure CollectDigests(const Dir: string; Digests: TStringList; var N, Bad: Integer; Depth: Integer = 0);
var
  sr: TSearchRec;
  p, txt: string;
  j: TJSONData;
  o: TJSONObject;
  a: TJSONArray;
  i: Integer;
  ss: TStringStream;
begin
  if (Depth > 8) or (FindFirst(IncludeTrailingPathDelimiter(Dir) + '*', faAnyFile or faSymLink{%H-}, sr) <> 0) then
    Exit;
  repeat
    if (sr.Name = '.') or (sr.Name = '..') or (sr.Name = '.tck-quarantine') or (sr.Attr and faSymLink <> 0) then
      Continue;
    p := IncludeTrailingPathDelimiter(Dir) + sr.Name;
    if sr.Attr and faDirectory <> 0 then
      CollectDigests(p, Digests, N, Bad, Depth + 1)
    else if (sr.Name <> '') and (sr.Name[1] <> '.') and (sr.Name[Length(sr.Name)] <> '~') and (sr.Size < 1024 * 1024) then   // bỏ .DS_Store, tệp sao lưu của trình soạn thảo
    begin
      ss := TStringStream.Create('');
      try
        try
          ss.LoadFromFile(p);
          txt := ss.DataString;
          if (Trim(txt) = '') or (Trim(txt)[1] <> '{') then
            raise Exception.Create('not a manifest');   {noi18n}
          j := GetJSON(txt);
          try
            if not (j is TJSONObject) then
              Inc(Bad)
            else
            begin
              o := TJSONObject(j);
              Inc(N);
              if o.Find('config') is TJSONObject then
                Digests.Add(TJSONObject(o.Find('config')).Get('digest', ''));
              if o.Find('layers') is TJSONArray then
              begin
                a := TJSONArray(o.Find('layers'));
                for i := 0 to a.Count - 1 do
                  if a.Items[i] is TJSONObject then
                    Digests.Add(a.Objects[i].Get('digest', ''));
              end;
            end;
          finally
            j.Free;
          end;
        except
          Inc(Bad);   // manifest hỏng / đang ghi dở – không dám coi blob nào là mồ côi
        end;
      finally
        ss.Free;
      end;
    end;
  until FindNext(sr) <> 0;
  SysUtils.FindClose(sr);
end;

procedure TScanJob.ScanOllama(R: TRuleResult);
var
  b, blobs, nm, dg: string;
  dig: TStringList;
  sr: TSearchRec;
  nman, nbad: Integer;
  cut: TDateTime;
begin
  // tệp mới hơn 1 ngày có thể đang được ollama pull ghi (lớp đã tải xong nhưng manifest chưa ghi) – không đụng
  cut := Now - 1;
  R.Bases := RulePaths(Rules[R.RuleIdx]);
  dig := TStringList.Create;
  try
    dig.Sorted := True;
    dig.Duplicates := dupIgnore;
    for b in R.Bases do
    begin
      blobs := IncludeTrailingPathDelimiter(b) + 'blobs';
      if not DirectoryExists(blobs) then
        Continue;
      R.Available := True;
      dig.Clear;
      nman := 0;
      nbad := 0;
      CollectDigests(IncludeTrailingPathDelimiter(b) + 'manifests', dig, nman, nbad);
      if FindFirst(IncludeTrailingPathDelimiter(blobs) + '*', faAnyFile or faSymLink{%H-}, sr) = 0 then
      begin
        repeat
          if sr.Attr and (faDirectory or faSymLink) <> 0 then
            Continue;
          nm := sr.Name;
          if FileDateToDateTime(sr.Time) > cut then
            Continue;
          if Pos('-partial', nm) > 0 then
            R.AddFile(IncludeTrailingPathDelimiter(blobs) + nm, sr.Size)
          else if (nman > 0) and (nbad = 0) and AnsiStartsStr('sha256-', nm) then
          begin
            // tên blob: sha256-<hex>; manifest ghi digest dạng sha256:<hex>
            dg := 'sha256:' + Copy(nm, 8, MaxInt);
            if dig.IndexOf(dg) < 0 then
              R.AddFile(IncludeTrailingPathDelimiter(blobs) + nm, sr.Size);
          end;
        until FindNext(sr) <> 0;
        SysUtils.FindClose(sr);
      end;
      if (nman = 0) or (nbad > 0) then
        R.Note := _('Không đọc được đủ manifest – chỉ dọn tệp tải dở (cũ hơn 1 ngày) để an toàn.');
    end;
  finally
    dig.Free;
  end;
end;

procedure TScanJob.ScanDocker(R: TRuleResult);
var
  exe, outp, ln: string;
  sl: TStringList;
  parts: TStringArray;
begin
  exe := FindTool('docker');
  if exe = '' then
  begin
    R.Note := _('Không thấy Docker trên máy này.');
    Exit;
  end;
  if RunCapture(exe, ['system', 'df', '--format', '{{.Type}}|{{.Reclaimable}}'], outp, 20000) <> 0 then
  begin
    R.Note := _('Docker chưa chạy (khởi động Docker Desktop / dịch vụ docker rồi quét lại).');
    Exit;
  end;
  R.Available := True;
  sl := TStringList.Create;
  try
    sl.Text := outp;
    for ln in sl do
    begin
      parts := ln.Split(['|']);
      if (Length(parts) = 2) and (Pos('build', LowerCase(parts[0])) > 0) then
        Inc(R.Bytes, ParseHumanSize(parts[1]));
    end;
  finally
    sl.Free;
  end;
  if RunCapture(exe, ['images', '-f', 'dangling=true', '--format', '{{.Size}}'], outp, 20000) = 0 then
  begin
    sl := TStringList.Create;
    try
      sl.Text := outp;
      for ln in sl do
        if Trim(ln) <> '' then
        begin
          Inc(R.Bytes, ParseHumanSize(ln));
          Inc(R.Count);
        end;
    finally
      sl.Free;
    end;
  end;
end;

{$IFDEF WINDOWS}
type
  TSHQueryRBInfo = packed record
    cbSize: DWORD;
    i64Size: Int64;
    i64NumItems: Int64;
  end;
function SHQueryRecycleBinW(pszRootPath: PWideChar; var pSHQueryRBInfo: TSHQueryRBInfo): HRESULT; stdcall;
  external 'shell32.dll';
{$ENDIF}

procedure TScanJob.ScanRecycle(R: TRuleResult);
{$IFDEF WINDOWS}
var
  info: TSHQueryRBInfo;
{$ELSE}
var
  dirs: TStringArray;
  d: string;
  opt: TScanOptions;
{$ENDIF}
begin
  {$IFDEF WINDOWS}
  FillChar(info, SizeOf(info), 0);
  info.cbSize := SizeOf(info);
  if SHQueryRecycleBinW(nil, info) = 0 then
  begin
    R.Bytes := info.i64Size;
    R.Count := info.i64NumItems;
    R.Available := True;
  end;
  {$ELSE}
  {$IFDEF DARWIN}
  dirs := [HomeDir + '/.Trash'];
  {$ELSE}
  d := EnvUtf8('XDG_DATA_HOME');
  if d = '' then
    d := HomeDir + '/.local/share';
  dirs := [d + '/Trash/files', d + '/Trash/info'];
  {$ENDIF}
  opt := Default(TScanOptions);
  for d in dirs do
    if DirectoryExists(d) then
    begin
      R.Available := True;
      Walk(R, d, 0, opt);   // liệt kê từng tệp – dọn = xoá hẳn từng tệp
      SetLength(R.Bases, Length(R.Bases) + 1);
      R.Bases[High(R.Bases)] := d;
    end;
  {$ENDIF}
end;

function RuleCmdExe(const R: TRule): string;
var
  parts: TStringArray;
begin
  Result := '';
  parts := R.Cmd.Split(['|']);
  if Length(parts) = 0 then
    Exit;
  Result := parts[0];
  {$IFDEF WINDOWS}
  if SameText(Result, 'DISM.exe') then
    Result := EnvUtf8('WINDIR') + '\System32\Dism.exe'
  else if SameText(Result, 'powershell.exe') then
    Result := EnvUtf8('WINDIR') + '\System32\WindowsPowerShell\v1.0\powershell.exe'
  else
    Result := FindTool(ChangeFileExt(Result, ''));
  {$ELSE}
  Result := FindTool(Result);
  {$ENDIF}
  if (Result <> '') and not FileExists(Result) then
    Result := '';
end;

function RuleCmdArgs(const R: TRule): TStringArray;
var
  parts: TStringArray;
  i: Integer;
begin
  Result := nil;
  parts := R.Cmd.Split(['|']);
  if Length(parts) < 2 then
    Exit;
  SetLength(Result, Length(parts) - 1);
  for i := 1 to High(parts) do
    Result[i - 1] := parts[i];
end;

procedure TScanJob.ScanCommand(R: TRuleResult);
var
  exe: string;
begin
  exe := RuleCmdExe(Rules[R.RuleIdx]);
  R.Bytes := -1;
  R.Available := exe <> '';
  if not R.Available then
    R.Note := Format(_('Không có %s trên máy này.'), [Rules[R.RuleIdx].Cmd.Split(['|'])[0]]);
end;

function TScanJob.ScanOne(Idx: Integer; const Opt: TScanOptions): TRuleResult;
var
  rl: TRule;
begin
  rl := Rules[Idx];
  Result := TRuleResult.Create(Idx);
  FCs.Enter;
  FCur := RuleName(rl);
  FCs.Leave;
  case rl.Kind of
    rkFiles, rkReport: ScanFiles(Result, Opt);
    rkZaloCache: ScanZalo(Result, False, Opt);
    rkZaloMedia: ScanZalo(Result, True, Opt);
    rkOllamaOrphans: ScanOllama(Result);
    rkDocker: ScanDocker(Result);
    rkRecycleBin: ScanRecycle(Result);
    rkCommand: ScanCommand(Result);
  end;
  if Length(rl.Close) > 0 then
    Result.Running := RunningOf(rl.Close);
  Result.NeedAdmin := rl.Admin and not IsElevated;
  if Result.Denied > 0 then
    Result.Note := Trim(Result.Note + ' ' + Format(_('%d thư mục không đọc được.'), [Result.Denied]));
  if Result.Count + Max(Result.Bytes, 0) = 0 then
    Result.Selected := Result.Selected and (rl.Kind = rkCommand);
end;

{ hai quy tắc trùng chỗ (VD %ALLUSERS% của gói máy chủ gồm cả tài khoản đang dùng, mac.caches chứa cache trình duyệt):
  tệp thuộc quy tắc có thư mục gốc **dài nhất** chứa nó (quy tắc riêng nhất – thường có danh sách ứng dụng phải đóng); bằng nhau thì
  quy tắc đứng trước. Không đếm hai lần, không dọn lách qua kiểm tra "ứng dụng đang mở" }
procedure DedupResults(const Res: TRuleResults);

  function BaseLen(R: TRuleResult; const P: string): Integer;
  var
    b: string;
  begin
    Result := 0;
    for b in R.Bases do
      if (Length(IncludeTrailingPathDelimiter(b)) > Result) and
        SameText(Copy(P, 1, Length(IncludeTrailingPathDelimiter(b))), IncludeTrailingPathDelimiter(b)) then
        Result := Length(IncludeTrailingPathDelimiter(b));
  end;

  function Under(const A, B: string): Boolean;   // A nằm trong (hoặc trùng) B
  var
    nb: string;
  begin
    nb := IncludeTrailingPathDelimiter(B);
    Result := SameText(Copy(IncludeTrailingPathDelimiter(A), 1, Length(nb)), nb);
  end;

  { hai kết quả có thể nhận cùng tệp: có thư mục gốc nằm trong nhau (tệp lẻ cũng là "gốc") }
  function Overlap(X, Y: TRuleResult): Boolean;
  var
    a, b: string;
  begin
    Result := False;
    for a in X.Bases do
      for b in Y.Bases do
        if Under(a, b) or Under(b, a) then
          Exit(True);
  end;

var
  all: TStringList;     // mọi tệp của các kết quả chồng nhau; Objects = chỉ số vào mảng own
  ownK, ownI, ownBl: array of Integer;
  keep: array of array of Boolean;
  part: array of Boolean;
  r: TRuleResult;
  i, k, j, n, g, w, total: Integer;
  nf: TStringList;
  ns: array of Int64;
begin
  // lượt 0: chỉ các quy tắc có thư mục gốc chồng nhau mới có thể trùng tệp – phần lớn không chồng, bỏ qua hẳn
  part := nil;
  SetLength(part, Length(Res));
  for k := 0 to High(Res) do
    if (Res[k] <> nil) and (Res[k].Files.Count > 0) and (Res[k].Count = Res[k].Files.Count) then
      for j := 0 to High(Res) do
        if (j <> k) and (Res[j] <> nil) and (Res[j].Files.Count > 0) and Overlap(Res[k], Res[j]) then
        begin
          part[k] := True;
          Break;
        end;
  total := 0;
  for k := 0 to High(Res) do
    if part[k] then
      Inc(total, Res[k].Files.Count);
  if total = 0 then
    Exit;
  // lượt 1: gom một lần rồi sắp xếp một lần – O(n log n) (chèn từng tệp vào danh sách đã sắp là O(n²): 1 triệu tệp > 2 phút)
  SetLength(ownK, total);
  SetLength(ownI, total);
  SetLength(ownBl, total);
  SetLength(keep, Length(Res));
  all := TStringList.Create;
  try
    {$IFDEF UNIX}{$IFNDEF DARWIN}all.CaseSensitive := True;{$ENDIF}{$ENDIF}
    all.Capacity := total;
    n := 0;
    for k := 0 to High(Res) do
      if part[k] then
      begin
        r := Res[k];
        SetLength(keep[k], r.Files.Count);
        for i := 0 to r.Files.Count - 1 do
        begin
          keep[k][i] := True;
          ownK[n] := k;
          ownI[n] := i;
          ownBl[n] := BaseLen(r, r.Files[i]);
          all.AddObject(r.Files[i], TObject(PtrInt(n)));
          Inc(n);
        end;
      end;
    all.Sort;
    // lượt 2: mỗi nhóm cùng đường dẫn – thuộc quy tắc có gốc dài nhất (riêng nhất); bằng nhau thì quy tắc đứng trước
    g := 0;
    while g < all.Count do
    begin
      j := g;
      while (j + 1 < all.Count) and ((all.Strings[j + 1] = all.Strings[g]) or
        (not all.CaseSensitive and SameText(all.Strings[j + 1], all.Strings[g]))) do
        Inc(j);
      if j > g then
      begin
        w := PtrInt(all.Objects[g]);
        for i := g + 1 to j do
        begin
          n := PtrInt(all.Objects[i]);
          if (ownBl[n] > ownBl[w]) or ((ownBl[n] = ownBl[w]) and (ownK[n] < ownK[w])) then
            w := n;
        end;
        for i := g to j do
        begin
          n := PtrInt(all.Objects[i]);
          if n <> w then
            keep[ownK[n]][ownI[n]] := False;
        end;
      end;
      g := j + 1;
    end;
  finally
    all.Free;
  end;
  // lượt 3: bỏ tệp khỏi các quy tắc không sở hữu
  for k := 0 to High(Res) do
  begin
    if not part[k] then
      Continue;
    r := Res[k];
    n := 0;
    for i := 0 to r.Files.Count - 1 do
      if not keep[k][i] then
        Inc(n);
    if n = 0 then
      Continue;
    nf := TStringList.Create;
    ns := nil;
    SetLength(ns, r.Files.Count);
    r.Bytes := 0;
    r.Count := 0;
    for i := 0 to r.Files.Count - 1 do
      if keep[k][i] then
      begin
        nf.Add(r.Files[i]);
        ns[nf.Count - 1] := r.Sizes[i];
        Inc(r.Bytes, r.Sizes[i]);
        Inc(r.Count);
      end;
    r.Files.Assign(nf);
    nf.Free;
    SetLength(ns, Max(64, r.Files.Count + 1));
    r.Sizes := ns;
  end;
end;

procedure TScanJob.Run(const Idx: array of Integer; const Opt: TScanOptions);
var
  i: Integer;
  r: TRuleResult;
begin
  FreeResults(Results);
  FTotal := Length(Idx);
  FDone := 0;
  for i := 0 to High(Idx) do
  begin
    if FCancel then
      Break;
    r := ScanOne(Idx[i], Opt);
    SetLength(Results, Length(Results) + 1);
    Results[High(Results)] := r;
    FCs.Enter;
    Inc(FDone);
    FCs.Leave;
  end;
  if not FCancel then   // đã bấm dừng: trả kết quả ngay, không gộp tệp trùng
    DedupResults(Results);
end;

{ ---------- TScanThread ---------- }

constructor TScanThread.Create(const Idx: array of Integer; Excludes: TStrings);
var
  i: Integer;
begin
  SetLength(FIdx, Length(Idx));
  for i := 0 to High(Idx) do
    FIdx[i] := Idx[i];
  FExcl := TStringList.Create;
  if Excludes <> nil then
    FExcl.Assign(Excludes);
  FOpt := Default(TScanOptions);
  FOpt.Excludes := FExcl;
  Job := TScanJob.Create;
  FreeOnTerminate := False;
  inherited Create(False);
end;

destructor TScanThread.Destroy;
begin
  Job.Free;
  FExcl.Free;
  inherited Destroy;
end;

procedure TScanThread.Execute;
begin
  try
    Job.Run(FIdx, FOpt);
  except
    // không để luồng chết im lặng: kết quả đến đâu dùng đến đó
  end;
  Done := True;
end;

initialization
  ProcCs := SyncObjs.TCriticalSection.Create;
  GExclCs := SyncObjs.TCriticalSection.Create;
  GExclNorm := TStringList.Create;

finalization
  GExclNorm.Free;
  GExclCs.Free;
  ProcCache.Free;
  ProcCs.Free;

end.
