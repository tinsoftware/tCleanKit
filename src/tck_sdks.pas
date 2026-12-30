unit tck_sdks;

{ AI & Lập trình › Runtime & SDK cũ: liệt kê các bản .NET SDK, Node.js (nvm), Python (pyenv), JDK, Android NDK, Rust toolchain
  đang nằm trên máy lập trình, đo dung lượng, đánh dấu bản đang dùng / mới nhất của từng dòng và GỢI Ý bản vá cũ có thể gỡ.
  Khám phá CHỈ ĐỌC, không đi theo symlink / junction. Gỡ chỉ khi người dùng bấm và CHỈ qua lệnh chính thức của công cụ quản lý
  (dotnet-core-uninstall, nvm, pyenv, rustup, sdkmanager, sdkman) – không bao giờ tự xoá thư mục; bản đang dùng không gỡ.
  Không phụ thuộc LCL. }

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils;

type
  TSdkKind = (skDotnet, skNode, skPython, skJava, skAndroidNdk, skRust);
  TSdkItem = record
    Kind: TSdkKind;
    Name: string;         // tên hiển thị: '.NET SDK', 'Node.js (nvm)', 'Python (pyenv)', 'JDK', 'Android NDK', 'Rust toolchain'
    Version, Path: string;
    Bytes: Int64;         // -1 = không rõ
    Current: Boolean;     // bản mặc định / đang dùng
    Newest: Boolean;      // mới nhất trong dòng (major) của nó
    Suggest: Boolean;     // bản vá cũ của một dòng đã có bản mới hơn, không phải bản đang dùng → gợi ý gỡ
    Manager: string;      // 'dotnet-core-uninstall' | 'nvm' | 'pyenv' | 'rustup' | 'sdkmanager' | 'sdkman' | 'apt' | 'Settings' | 'IDE' …
    RemoveCmd: string;    // lệnh chính thức hiện cho người dùng ('' = gỡ tay, xem Note)
    RemoveExe: string;    // đường dẫn đầy đủ của công cụ sẽ chạy; '' khi công cụ chưa cài (chỉ hiện RemoveCmd / Note)
    RemoveArgs: TStringArray;
    Note: string;         // gợi ý đã dịch
  end;
  TSdkItems = array of TSdkItem;

{ khám phá chỉ đọc; Cancel có thể nil }
function ListSdks(Cancel: PBoolean): TSdkItems;
{ chạy RemoveExe RemoveArgs (chỉ công cụ chính thức, giới hạn 10 phút); từ chối khi RemoveExe = '' hoặc Current = True }
function RemoveSdk(const It: TSdkItem; out Err: string): Boolean;
function SdkKindName(K: TSdkKind): string;

implementation

uses
  {$IFDEF UNIX}BaseUnix,{$ENDIF}
  Process, StrUtils, Math, tck_sys, tck_i18n, tck_relocate;

const
  SIZE_MS = 5000;                 // đo một mục tối đa ~5 giây
  REMOVE_MS = 10 * 60 * 1000;     // lệnh gỡ tối đa 10 phút

{ ---------- tiện ích ---------- }

function Cancelled(Cancel: PBoolean): Boolean; inline;
begin
  Result := (Cancel <> nil) and Cancel^;
end;

function HomeDir: string;
begin
  {$IFDEF WINDOWS}
  Result := EnvUtf8('USERPROFILE');      {noi18n}
  {$ELSE}
  Result := EnvUtf8('HOME');             {noi18n}
  {$ENDIF}
  Result := ExcludeTrailingPathDelimiter(Result);
end;

function JoinP(const A, B: string): string;
begin
  Result := IncludeTrailingPathDelimiter(A) + B;
end;

function EnvOr(const Name, Def: string): string;
begin
  Result := EnvUtf8(Name);
  if Result = '' then
    Result := Def;
  Result := ExcludeTrailingPathDelimiter(Result);
end;

function SamePath(const A, B: string): Boolean;
var
  x, y: string;
begin
  x := ExcludeTrailingPathDelimiter(A);
  y := ExcludeTrailingPathDelimiter(B);
  {$IFDEF WINDOWS}
  Result := SameText(x, y);
  {$ELSE}
  Result := x = y;
  {$ENDIF}
end;

{ B nằm trong A (hoặc trùng) }
function PathUnder(const A, B: string): Boolean;
var
  x, y: string;
begin
  x := IncludeTrailingPathDelimiter(A);
  y := IncludeTrailingPathDelimiter(B);
  {$IFDEF WINDOWS}
  Result := AnsiStartsText(x, y);
  {$ELSE}
  Result := AnsiStartsStr(x, y);
  {$ENDIF}
end;

function ReadFirstLine(const FN: string): string;
var
  L: TStringList;
  i: Integer;
begin
  Result := '';
  if not FileExists(FN) then
    Exit;
  L := TStringList.Create;
  try
    try
      L.LoadFromFile(FN);
    except
      Exit;
    end;
    for i := 0 to L.Count - 1 do
      if Trim(L[i]) <> '' then
        Exit(Trim(L[i]));
  finally
    L.Free;
  end;
end;

{ tên thư mục con thật (không kể liên kết, không kể tệp) }
procedure SubDirs(const D: string; L: TStrings);
var
  sr: TSearchRec;
begin
  L.Clear;
  if not DirectoryExists(D) then
    Exit;
  if FindFirst(JoinP(D, '*'), faAnyFile or faDirectory or faSymLink{%H-}, sr) = 0 then
  begin
    repeat
      if (sr.Name = '.') or (sr.Name = '..') or IsLinkEntry(sr.Attr) or ((sr.Attr and faSymLink{%H-}) <> 0) then
        Continue;
      if (sr.Attr and faDirectory) <> 0 then
        L.Add(sr.Name);
    until FindNext(sr) <> 0;
    SysUtils.FindClose(sr);
  end;
end;

{ dung lượng thư mục, không đi theo liên kết, dừng sau ~5 giây (trả phần đã đếm) }
function DirBytes(const Dir: string; Cancel: PBoolean): Int64;
var
  t0: QWord;
  total: Int64;

  procedure Walk(const D: string; Depth: Integer);
  var
    sr: TSearchRec;
  begin
    if (Depth > 64) or Cancelled(Cancel) or (GetTickCount64 - t0 > SIZE_MS) then
      Exit;
    if FindFirst(JoinP(D, '*'), faAnyFile or faDirectory or faSymLink{%H-}, sr) = 0 then
    begin
      repeat
        if (sr.Name = '.') or (sr.Name = '..') then
          Continue;
        if IsLinkEntry(sr.Attr) then
          Continue;
        {$IFNDEF WINDOWS}
        if (sr.Attr and faSymLink{%H-}) <> 0 then
          Continue;
        {$ENDIF}
        if (sr.Attr and faDirectory) <> 0 then
          Walk(JoinP(D, sr.Name), Depth + 1)
        else
          Inc(total, sr.Size);
      until (FindNext(sr) <> 0) or Cancelled(Cancel) or (GetTickCount64 - t0 > SIZE_MS);
      SysUtils.FindClose(sr);
    end;
  end;

begin
  if not DirectoryExists(Dir) then
    Exit(-1);
  total := 0;
  t0 := GetTickCount64;
  Walk(Dir, 0);
  Result := total;
end;

{ ---------- phiên bản ---------- }

type
  TNums = array of Int64;

{ tách số: bỏ phần chữ đầu (v, jdk-, jdk), đọc các số ngăn bởi . _ ; Tail = phần chữ đầu + phần còn lại sau dãy số }
procedure VerSplit(const S: string; out Nums: TNums; out Tail: string);
var
  i, n: Integer;
  cur: Int64;
  inNum: Boolean;
begin
  Nums := nil;
  i := 1;
  n := Length(S);
  while (i <= n) and not (S[i] in ['0'..'9']) do
    Inc(i);
  Tail := Copy(S, 1, i - 1);
  if i > n then
    Exit;
  cur := 0;
  inNum := False;
  while i <= n do
  begin
    if S[i] in ['0'..'9'] then
    begin
      if cur < High(Int64) div 20 then
        cur := cur * 10 + Ord(S[i]) - 48;
      inNum := True;
    end
    else if (S[i] in ['.', '_']) and inNum and (i < n) and (S[i + 1] in ['0'..'9']) then
    begin
      SetLength(Nums, Length(Nums) + 1);
      Nums[High(Nums)] := cur;
      cur := 0;
      inNum := False;
    end
    else
      Break;
    Inc(i);
  end;
  if inNum then
  begin
    SetLength(Nums, Length(Nums) + 1);
    Nums[High(Nums)] := cur;
  end;
  Tail := Tail + Copy(S, i, MaxInt);
end;

function VerCmp(const A, B: string): Integer;
var
  na, nb: TNums;
  ta, tb: string;
  i: Integer;
  x, y: Int64;
begin
  VerSplit(A, na, ta);
  VerSplit(B, nb, tb);
  for i := 0 to Max(High(na), High(nb)) do
  begin
    if i <= High(na) then x := na[i] else x := 0;
    if i <= High(nb) then y := nb[i] else y := 0;
    if x < y then Exit(-1);
    if x > y then Exit(1);
  end;
  Result := CompareStr(A, B);
  if Result < 0 then Result := -1 else if Result > 0 then Result := 1;
end;

{ khoá "dòng" của phiên bản: N số đầu + phần chữ; '' = không có số (kênh stable / nightly…) }
function LineKey(const V: string; Parts: Integer; JavaStyle: Boolean): string;
var
  nums: TNums;
  tail: string;
  i: Integer;
begin
  Result := '';
  VerSplit(V, nums, tail);
  if Length(nums) = 0 then
    Exit;
  // Java cũ 1.8.0_x → dòng 8
  if JavaStyle and (nums[0] = 1) and (Length(nums) > 1) then
    Delete(nums, 0, 1);
  for i := 0 to Min(Parts, Length(nums)) - 1 do
    Result := Result + IntToStr(nums[i]) + '.';
  Result := Result + '|' + LowerCase(tail);
end;

{ ký tự an toàn cho tham số lệnh / chuỗi shell }
function SafeToken(const S: string): Boolean;
var
  c: Char;
begin
  Result := (S <> '') and (Length(S) <= 128) and (S[1] <> '-');
  if Result then
    for c in S do
      if not (c in ['A'..'Z', 'a'..'z', '0'..'9', '.', '_', '+', '-']) then
        Exit(False);
end;

{ ^v?\d+\.\d+\.\d+$ }
function NodeVerOk(const S: string): Boolean;
var
  i, parts, digits: Integer;
begin
  Result := False;
  i := 1;
  if (S <> '') and (S[1] = 'v') then
    Inc(i);
  parts := 1;
  digits := 0;
  while i <= Length(S) do
  begin
    if S[i] in ['0'..'9'] then
      Inc(digits)
    else if S[i] = '.' then
    begin
      if digits = 0 then Exit;
      Inc(parts);
      digits := 0;
    end
    else
      Exit;
    Inc(i);
  end;
  Result := (parts = 3) and (digits > 0);
end;

function Arr(const A: array of string): TStringArray;
var
  i: Integer;
begin
  Result := nil;
  SetLength(Result, Length(A));
  for i := 0 to High(A) do
    Result[i] := A[i];
end;

function NewItem(K: TSdkKind; const AName, AVer, APath, AManager: string; Cancel: PBoolean): TSdkItem;
begin
  Result := Default(TSdkItem);
  Result.Kind := K;
  Result.Name := AName;
  Result.Version := AVer;
  Result.Path := ExcludeTrailingPathDelimiter(APath);
  Result.Manager := AManager;
  Result.Bytes := DirBytes(APath, Cancel);
end;

procedure Push(var L: TSdkItems; const It: TSdkItem);
var
  i: Integer;
begin
  for i := 0 to High(L) do
    if SamePath(L[i].Path, It.Path) then
      Exit;                                // cùng thư mục (VD ANDROID_HOME = ANDROID_SDK_ROOT) không kể hai lần
  SetLength(L, Length(L) + 1);
  L[High(L)] := It;
end;

function FirstFile(const Cands: array of string): string;
var
  c: string;
begin
  Result := '';
  for c in Cands do
    if (c <> '') and FileExists(c) then
      Exit(c);
end;

function BashExe: string;
begin
  Result := FirstFile(['/bin/bash', '/usr/bin/bash', '/usr/local/bin/bash', '/opt/homebrew/bin/bash']);   {noi18n}
end;

{ ---------- .NET ---------- }

procedure FindDotnet(var L: TSdkItems; Cancel: PBoolean);
var
  exe, outp, ln, ver, dir, unTool: string;
  roots, vers, dirs, sub: TStringList;
  i, b1, b2: Integer;
  it: TSdkItem;
  newest: string;
begin
  vers := TStringList.Create;
  dirs := TStringList.Create;
  roots := TStringList.Create;
  sub := TStringList.Create;
  try
    exe := FindTool('dotnet');                                                         {noi18n}
    if exe = '' then
      exe := FirstFile([
        {$IFDEF WINDOWS}
        JoinP(EnvUtf8('ProgramFiles'), 'dotnet\dotnet.exe'),                           {noi18n}
        {$ENDIF}
        '/usr/share/dotnet/dotnet', '/usr/lib/dotnet/dotnet', '/usr/local/share/dotnet/dotnet',  {noi18n}
        '/opt/homebrew/opt/dotnet/libexec/dotnet', JoinP(HomeDir, '.dotnet/dotnet')]);  {noi18n}
    if exe <> '' then
    begin
      // "8.0.404 [C:\Program Files\dotnet\sdk]"
      if RunCapture(exe, ['--list-sdks'], outp, 20000) = 0 then                        {noi18n}
        with TStringList.Create do
        try
          Text := outp;
          for i := 0 to Count - 1 do
          begin
            ln := Trim(Strings[i]);
            b1 := Pos(' [', ln);
            b2 := RPos(']', ln);
            if (b1 > 1) and (b2 > b1) then
            begin
              ver := Copy(ln, 1, b1 - 1);
              dir := Copy(ln, b1 + 2, b2 - b1 - 2);
              if SafeToken(ver) and DirectoryExists(JoinP(dir, ver)) then
              begin
                vers.Add(ver);
                dirs.Add(dir);
              end;
            end;
          end;
        finally
          Free;
        end;
      // dotnet có mà không liệt kê được → đọc thư mục sdk cạnh dotnet
      if vers.Count = 0 then
        roots.Add(JoinP(ExtractFileDir(exe), 'sdk'));                                  {noi18n}
    end;
    for i := 0 to roots.Count - 1 do
    begin
      SubDirs(roots[i], sub);
      for ver in sub do
        if (ver <> '') and (ver[1] in ['0'..'9']) and SafeToken(ver) and FileExists(JoinP(JoinP(roots[i], ver), 'dotnet.dll')) then
        begin
          vers.Add(ver);
          dirs.Add(roots[i]);
        end;
    end;
    if vers.Count = 0 then
      Exit;

    unTool := FindTool('dotnet-core-uninstall');                                       {noi18n}
    {$IFDEF WINDOWS}
    if unTool = '' then
      unTool := FirstFile([JoinP(EnvUtf8('ProgramFiles(x86)'), 'dotnet-core-uninstall\dotnet-core-uninstall.exe'),   {noi18n}
        JoinP(EnvUtf8('ProgramFiles'), 'dotnet-core-uninstall\dotnet-core-uninstall.exe')]);                         {noi18n}
    {$ENDIF}
    newest := '';
    for i := 0 to vers.Count - 1 do
      if (newest = '') or (VerCmp(vers[i], newest) > 0) then
        newest := vers[i];
    for i := 0 to vers.Count - 1 do
    begin
      if Cancelled(Cancel) then
        Exit;
      ver := vers[i];
      it := NewItem(skDotnet, '.NET SDK', ver, JoinP(dirs[i], ver), '', Cancel);      {noi18n}
      it.Current := ver = newest;
      {$IF defined(WINDOWS) or defined(DARWIN)}
      it.Manager := 'dotnet-core-uninstall';                                           {noi18n}
      it.RemoveCmd := 'dotnet-core-uninstall remove ' + ver + ' --sdk --yes';          {noi18n}
      if unTool <> '' then
      begin
        it.RemoveExe := unTool;
        it.RemoveArgs := Arr(['remove', ver, '--sdk', '--yes']);                        {noi18n}
        it.Note := _('Cần quyền quản trị. Bản SDK mới nhất luôn được giữ lại.');
      end
      else
        {$IFDEF WINDOWS}
        it.Note := _('Chưa cài công cụ dotnet-core-uninstall – có thể gỡ trong Cài đặt › Ứng dụng (Microsoft .NET SDK).');
        {$ELSE}
        it.Note := _('Chưa cài công cụ dotnet-core-uninstall của Microsoft – cài công cụ này rồi chạy lệnh trên.');
        {$ENDIF}
      {$ELSE}
      if PathUnder(HomeDir, it.Path) then
      begin
        it.Manager := 'dotnet-install';                                                {noi18n}
        it.Note := _('Cài bằng tập lệnh dotnet-install: gỡ bằng cách xoá thư mục phiên bản này trong trình quản lý tệp.');
      end
      else
      begin
        it.Manager := 'apt';                                                           {noi18n}
        it.Note := _('Cài từ gói của hệ điều hành: gỡ gói dotnet-sdk tương ứng bằng trình quản lý gói (apt / dnf).');
      end;
      {$ENDIF}
      Push(L, it);
    end;
  finally
    vers.Free;
    dirs.Free;
    roots.Free;
    sub.Free;
  end;
end;

{ ---------- Node.js (nvm) ---------- }

{ bản mới nhất khớp tiền tố "20" / "v20.11" / "v20.11.1" }
function MatchPrefix(const Vers: TStrings; Alias: string): string;
var
  v, a: string;
begin
  Result := '';
  a := Alias;
  if (a <> '') and (a[1] = 'v') then
    Delete(a, 1, 1);
  if (a = '') or not (a[1] in ['0'..'9']) then
    Exit;
  for v in Vers do
  begin
    if (Copy(v, 2, MaxInt) = a) or AnsiStartsStr(a + '.', Copy(v, 2, MaxInt)) then
      if (Result = '') or (VerCmp(v, Result) > 0) then
        Result := v;
  end;
end;

procedure FindNvm(var L: TSdkItems; Cancel: PBoolean);
var
  root, base, alias, cur, tgt, nvmExe, nvmSh, ver, p, bash, pathEnv: string;
  vers: TStringList;
  i, k: Integer;
  it: TSdkItem;
  parts: TStringArray;
begin
  vers := TStringList.Create;
  try
    cur := '';
    nvmExe := '';
    nvmSh := '';
    {$IFDEF WINDOWS}
    root := EnvOr('NVM_HOME', JoinP(EnvUtf8('APPDATA'), 'nvm'));                       {noi18n}
    base := root;
    SubDirs(base, vers);
    for i := vers.Count - 1 downto 0 do
      if not ((vers[i] <> '') and (vers[i][1] = 'v') and FileExists(JoinP(JoinP(base, vers[i]), 'node.exe'))) then
        vers.Delete(i);
    // bản đang dùng = đích của liên kết NVM_SYMLINK (mặc định C:\Program Files\nodejs)
    p := EnvOr('NVM_SYMLINK', JoinP(EnvUtf8('ProgramFiles'), 'nodejs'));              {noi18n}
    if LinkTarget(p, tgt) then
      for i := 0 to vers.Count - 1 do
        if SamePath(tgt, JoinP(base, vers[i])) then
          cur := vers[i];
    nvmExe := FirstFile([JoinP(root, 'nvm.exe')]);                                     {noi18n}
    if nvmExe = '' then
      nvmExe := FindTool('nvm');                                                       {noi18n}
    {$ELSE}
    root := EnvOr('NVM_DIR', JoinP(HomeDir, '.nvm'));                                  {noi18n}
    base := JoinP(root, 'versions/node');                                              {noi18n}
    SubDirs(base, vers);
    for i := vers.Count - 1 downto 0 do
      if not NodeVerOk(vers[i]) then
        vers.Delete(i);
    // alias mặc định: "20", "v20.11.1", "lts/*", "lts/iron", "node", "stable" – xử lý lỏng
    alias := ReadFirstLine(JoinP(root, 'alias/default'));                              {noi18n}
    for k := 1 to 3 do
      if AnsiStartsStr('lts/', alias) then                                             {noi18n}
      begin
        // nvm ghi alias lts/* trong tệp alias/lts/* (tên tệp đúng là "*")
        if Pos('..', alias) = 0 then
          p := ReadFirstLine(JoinP(root, 'alias/' + alias))                            {noi18n}
        else
          p := '';
        if p <> '' then
          alias := p
        else
          Break;
      end;
    if (alias = 'node') or (alias = 'stable') or AnsiStartsStr('lts/', alias) then     {noi18n}
    begin
      for i := 0 to vers.Count - 1 do
        if AnsiStartsStr('lts/', alias) then
        begin
          // lts chưa giải được → bản mới nhất có số dòng chẵn
          if (StrToIntDef(Copy(vers[i], 2, Pos('.', vers[i]) - 2), 1) mod 2 = 0) and
            ((cur = '') or (VerCmp(vers[i], cur) > 0)) then
            cur := vers[i];
        end
        else if (cur = '') or (VerCmp(vers[i], cur) > 0) then
          cur := vers[i];
    end
    else
      cur := MatchPrefix(vers, alias);
    nvmSh := FirstFile([JoinP(root, 'nvm.sh')]);                                       {noi18n}
    {$ENDIF}
    if vers.Count = 0 then
      Exit;
    // bản đang nằm trong PATH của phiên này cũng là bản đang dùng
    pathEnv := EnvUtf8('PATH');                                                        {noi18n}
    bash := BashExe;
    for i := 0 to vers.Count - 1 do
    begin
      if Cancelled(Cancel) then
        Exit;
      ver := vers[i];
      it := NewItem(skNode, 'Node.js (nvm)', ver, JoinP(base, ver), 'nvm', Cancel);    {noi18n}
      it.Current := ver = cur;
      if not it.Current and (pathEnv <> '') then
      begin
        parts := pathEnv.Split([PathSeparator]);
        for p in parts do
          if (p <> '') and (SamePath(p, it.Path) or SamePath(p, JoinP(it.Path, 'bin'))) then   {noi18n}
            it.Current := True;
      end;
      if not NodeVerOk(ver) then
        Continue;
      {$IFDEF WINDOWS}
      it.RemoveCmd := 'nvm uninstall ' + Copy(ver, 2, MaxInt);                         {noi18n}
      if nvmExe <> '' then
      begin
        it.RemoveExe := nvmExe;
        it.RemoveArgs := Arr(['uninstall', Copy(ver, 2, MaxInt)]);                     {noi18n}
      end
      else
        it.Note := _('Không tìm thấy nvm.exe – mở cửa sổ lệnh và chạy lệnh trên.');
      {$ELSE}
      it.RemoveCmd := 'nvm uninstall ' + ver;                                          {noi18n}
      // nvm là hàm của shell → chạy qua bash; đường dẫn và phiên bản truyền làm tham số vị trí, không ghép vào chuỗi lệnh
      if (nvmSh <> '') and (bash <> '') then
      begin
        it.RemoveExe := bash;
        it.RemoveArgs := Arr(['-c', 'export NVM_DIR="$(dirname "$1")"; . "$1" && nvm uninstall "$2"',   {noi18n}
          'tck-nvm', nvmSh, ver]);                                                     {noi18n}
      end
      else
        it.Note := _('Không tìm thấy nvm.sh – mở cửa sổ dòng lệnh và chạy lệnh trên.');
      {$ENDIF}
      Push(L, it);
    end;
  finally
    vers.Free;
  end;
end;

{ ---------- Python (pyenv) ---------- }

procedure FindPyenv(var L: TSdkItems; Cancel: PBoolean);
var
  root, base, tool, ver, ln, envVer: string;
  vers, cur: TStringList;
  i: Integer;
  it: TSdkItem;
  w: string;
begin
  vers := TStringList.Create;
  cur := TStringList.Create;
  try
    {$IFDEF WINDOWS}
    root := EnvOr('PYENV', JoinP(HomeDir, '.pyenv\pyenv-win'));                        {noi18n}
    tool := FirstFile([JoinP(root, 'bin\pyenv.bat')]);                                 {noi18n}
    {$ELSE}
    root := EnvOr('PYENV_ROOT', JoinP(HomeDir, '.pyenv'));                             {noi18n}
    tool := FirstFile([JoinP(root, 'bin/pyenv'), JoinP(root, 'libexec/pyenv')]);       {noi18n}
    {$ENDIF}
    if tool = '' then
      tool := FindTool('pyenv');                                                       {noi18n}
    base := JoinP(root, 'versions');                                                   {noi18n}
    SubDirs(base, vers);
    if vers.Count = 0 then
      Exit;
    // bản toàn cục: tệp version (mỗi dòng / mỗi từ một bản) + PYENV_VERSION của phiên này
    if FileExists(JoinP(root, 'version')) then                                         {noi18n}
      with TStringList.Create do
      try
        try
          LoadFromFile(JoinP(root, 'version'));                                        {noi18n}
        except
        end;
        for ln in Text.Split([#10, #13, ' ', #9], TStringSplitOptions.ExcludeEmpty) do
          cur.Add(Trim(ln));
      finally
        Free;
      end;
    envVer := EnvUtf8('PYENV_VERSION');                                                {noi18n}
    for w in envVer.Split([':', ' '], TStringSplitOptions.ExcludeEmpty) do
      cur.Add(w);
    for i := 0 to vers.Count - 1 do
    begin
      if Cancelled(Cancel) then
        Exit;
      ver := vers[i];
      it := NewItem(skPython, 'Python (pyenv)', ver, JoinP(base, ver), 'pyenv', Cancel);   {noi18n}
      it.Current := cur.IndexOf(ver) >= 0;
      if SafeToken(ver) then
      begin
        it.RemoveCmd := 'pyenv uninstall -f ' + ver;                                   {noi18n}
        if tool <> '' then
        begin
          it.RemoveExe := tool;
          it.RemoveArgs := Arr(['uninstall', '-f', ver]);                              {noi18n}
        end
        else
          it.Note := _('Không tìm thấy lệnh pyenv – mở cửa sổ dòng lệnh và chạy lệnh trên.');
      end;
      Push(L, it);
    end;
  finally
    vers.Free;
    cur.Free;
  end;
end;

{ ---------- Java ---------- }

function JavaBin(const Dir: string): Boolean;
begin
  Result := FileExists(JoinP(Dir, 'bin' + PathDelim + ExeName('java'))) or                         {noi18n}
    FileExists(JoinP(Dir, 'Contents/Home/bin/java')) or FileExists(JoinP(Dir, 'jre/bin/' + ExeName('java')));   {noi18n}
end;

{$IFDEF UNIX}
{ đi theo chuỗi liên kết của một TỆP (chỉ để biết bản đang dùng – không đọc nội dung) }
function ResolveLinks(const FN: string): string;
var
  i: Integer;
  t: RawByteString;
begin
  Result := FN;
  for i := 1 to 8 do
  begin
    t := '';
    if not FileGetSymLinkTarget(Result, t) or (t = '') then
      Break;
    if t[1] <> '/' then
      t := ExpandFileName(JoinP(ExtractFileDir(Result), t));
    Result := t;
  end;
end;
{$ENDIF}

{ thư mục JDK (lấy từ JAVA_HOME / java đang dùng) có trùng / chứa Dir }
function IsJavaCurrent(const Dir, JavaHome, ActiveJava: string): Boolean;
begin
  Result := ((JavaHome <> '') and (SamePath(Dir, JavaHome) or PathUnder(Dir, JavaHome))) or
    ((ActiveJava <> '') and PathUnder(Dir, ActiveJava));
end;

{ gói chứa thư mục (dpkg / rpm) – chỉ đọc }
function OwningPackages(const Dir: string; out Mgr: string): string;
var
  tool, outp, ln: string;
  i, c: Integer;
begin
  Result := '';
  Mgr := '';
  tool := FindTool('dpkg-query');                                                      {noi18n}
  if tool <> '' then
  begin
    if RunCapture(tool, ['-S', Dir], outp, 10000) = 0 then                             {noi18n}
    begin
      // "openjdk-17-jdk:amd64, openjdk-17-jre:amd64: /usr/lib/jvm/java-17-openjdk-amd64"
      ln := Trim(outp);
      i := Pos(LineEnding, ln);
      if i > 0 then
        ln := Copy(ln, 1, i - 1);
      c := Pos(': ', ln);
      if c > 0 then
      begin
        Result := StringReplace(Copy(ln, 1, c - 1), ',', '', [rfReplaceAll]);
        Mgr := 'apt';                                                                  {noi18n}
      end;
    end;
    Exit;
  end;
  tool := FindTool('rpm');                                                             {noi18n}
  if (tool <> '') and (RunCapture(tool, ['-qf', '--qf', '%{NAME}\n', Dir], outp, 10000) = 0) then   {noi18n}
  begin
    Result := Trim(StringReplace(Trim(outp), LineEnding, ' ', [rfReplaceAll]));
    Mgr := 'dnf';                                                                      {noi18n}
  end;
end;

procedure FindJava(var L: TSdkItems; Cancel: PBoolean);
var
  javaHome, active, d, ver, sdkRoot, init, bash, pk, mgr: string;
  sub: TStringList;
  it: TSdkItem;

  procedure AddDir(const Parent, Sub, AName, AManager: string);
  begin
    it := NewItem(skJava, AName, Sub, JoinP(Parent, Sub), AManager, Cancel);
    it.Current := IsJavaCurrent(it.Path, javaHome, active);
  end;

  procedure Scan(const Parent, AName, AManager, ANote, Prefix: string);
  var
    s: string;
  begin
    SubDirs(Parent, sub);
    for s in sub do
    begin
      if Cancelled(Cancel) then
        Exit;
      if (Prefix <> '') and not AnsiStartsText(Prefix, s) then
        Continue;
      if not JavaBin(JoinP(Parent, s)) then
        Continue;
      AddDir(Parent, s, AName, AManager);
      it.Note := ANote;
      Push(L, it);
    end;
  end;

begin
  sub := TStringList.Create;
  try
    javaHome := ExcludeTrailingPathDelimiter(EnvUtf8('JAVA_HOME'));                    {noi18n}
    active := '';
    {$IFDEF UNIX}
    if FileExists('/usr/bin/java') then                                                {noi18n}
      active := ResolveLinks('/usr/bin/java');                                         {noi18n}
    if active = '/usr/bin/java' then                                                   {noi18n}
      active := '';
    {$ENDIF}

    {$IFDEF WINDOWS}
    d := EnvUtf8('ProgramFiles');                                                      {noi18n}
    Scan(JoinP(d, 'Java'), 'JDK', 'Settings', _('Gỡ trong Cài đặt › Ứng dụng.'), '');   {noi18n}
    Scan(JoinP(d, 'Eclipse Adoptium'), 'JDK (Adoptium)', 'Settings', _('Gỡ trong Cài đặt › Ứng dụng.'), '');   {noi18n}
    Scan(JoinP(d, 'Microsoft'), 'JDK (Microsoft)', 'Settings', _('Gỡ trong Cài đặt › Ứng dụng.'), 'jdk-');   {noi18n}
    Scan(JoinP(d, 'Zulu'), 'JDK (Zulu)', 'Settings', _('Gỡ trong Cài đặt › Ứng dụng.'), '');   {noi18n}
    {$ENDIF}

    {$IFDEF DARWIN}
    SubDirs('/Library/Java/JavaVirtualMachines', sub);                                 {noi18n}
    for ver in sub do
      if JavaBin(JoinP('/Library/Java/JavaVirtualMachines', ver)) then                 {noi18n}
      begin
        AddDir('/Library/Java/JavaVirtualMachines', ver, 'JDK', 'manual');             {noi18n}
        if SafeToken(ver) then
          it.RemoveCmd := 'sudo rm -rf "/Library/Java/JavaVirtualMachines/' + ver + '"';   {noi18n}
        it.Note := _('Gỡ tay theo hướng dẫn của nhà cung cấp JDK (cần quyền quản trị).');
        Push(L, it);
      end;
    Scan(JoinP(HomeDir, 'Library/Java/JavaVirtualMachines'), 'JDK (IDE)', 'IDE',      {noi18n}
      _('JDK do IntelliJ IDEA tải về: quản lý trong IntelliJ › Project Structure › SDKs.'), '');
    {$ENDIF}

    {$IF defined(UNIX) and not defined(DARWIN)}
    SubDirs('/usr/lib/jvm', sub);                                                      {noi18n}
    for ver in sub do
    begin
      if Cancelled(Cancel) then
        Exit;
      d := JoinP('/usr/lib/jvm', ver);                                                 {noi18n}
      if not JavaBin(d) then
        Continue;
      AddDir('/usr/lib/jvm', ver, 'JDK', 'apt');                                       {noi18n}
      pk := OwningPackages(d, mgr);
      if mgr <> '' then
        it.Manager := mgr;
      if pk <> '' then
        it.RemoveCmd := 'sudo ' + IfThen(mgr = 'dnf', 'dnf', 'apt') + ' remove ' + pk;  {noi18n}
      it.Note := _('Gỡ gói JDK bằng trình quản lý gói của hệ điều hành (cần quyền quản trị).');
      Push(L, it);
    end;
    {$ENDIF}

    // SDKMAN!
    {$IFDEF UNIX}
    sdkRoot := EnvOr('SDKMAN_DIR', JoinP(HomeDir, '.sdkman'));                         {noi18n}
    init := FirstFile([JoinP(sdkRoot, 'bin/sdkman-init.sh')]);                         {noi18n}
    bash := BashExe;
    d := JoinP(sdkRoot, 'candidates/java');                                            {noi18n}
    SubDirs(d, sub);
    for ver in sub do
    begin
      if Cancelled(Cancel) then
        Exit;
      if ver = 'current' then                                                          {noi18n}
        Continue;
      AddDir(d, ver, 'JDK (SDKMAN!)', 'sdkman');                                       {noi18n}
      // bản mặc định = đích của liên kết candidates/java/current
      if LinkTarget(JoinP(d, 'current'), pk) and SamePath(pk, it.Path) then            {noi18n}
        it.Current := True;
      if SafeToken(ver) then
      begin
        it.RemoveCmd := 'sdk uninstall java ' + ver;                                   {noi18n}
        if (init <> '') and (bash <> '') then
        begin
          it.RemoveExe := bash;
          it.RemoveArgs := Arr(['-c', 'export SDKMAN_DIR="$(dirname "$(dirname "$1")")"; . "$1" && sdk uninstall java "$2"',  {noi18n}
            'tck-sdkman', init, ver]);                                                 {noi18n}
        end
        else
          it.Note := _('Không tìm thấy SDKMAN! – mở cửa sổ dòng lệnh và chạy lệnh trên.');
      end;
      Push(L, it);
    end;
    {$ENDIF}

    // JDK do IntelliJ IDEA tải về
    Scan(JoinP(HomeDir, '.jdks'), 'JDK (IDE)', 'IDE',                                  {noi18n}
      _('JDK do IntelliJ IDEA tải về: quản lý trong IntelliJ › Project Structure › SDKs.'), '');
  finally
    sub.Free;
  end;
end;

{ ---------- Android NDK ---------- }

procedure FindNdk(var L: TSdkItems; Cancel: PBoolean);
var
  roots, sub, cmdl: TStringList;
  r, sdk, ndk, ver, tool, c: string;
  i: Integer;
  it: TSdkItem;
begin
  roots := TStringList.Create;
  sub := TStringList.Create;
  cmdl := TStringList.Create;
  try
    roots.Add(EnvUtf8('ANDROID_HOME'));                                                {noi18n}
    roots.Add(EnvUtf8('ANDROID_SDK_ROOT'));                                            {noi18n}
    {$IFDEF WINDOWS}
    roots.Add(JoinP(EnvUtf8('LOCALAPPDATA'), 'Android\Sdk'));                          {noi18n}
    {$ELSE}
    roots.Add(JoinP(HomeDir, 'Android/Sdk'));                                          {noi18n}
    roots.Add(JoinP(HomeDir, 'Library/Android/sdk'));                                  {noi18n}
    {$ENDIF}
    for i := 0 to roots.Count - 1 do
    begin
      sdk := ExcludeTrailingPathDelimiter(roots[i]);
      if (sdk = '') or not DirectoryExists(JoinP(sdk, 'ndk')) then                     {noi18n}
        Continue;
      // sdkmanager: cmdline-tools/latest, rồi cmdline-tools/<bản>, rồi tools/bin cũ
      tool := FirstFile([JoinP(sdk, 'cmdline-tools' + PathDelim + 'latest' + PathDelim + 'bin' + PathDelim + 'sdkmanager'   {noi18n}
        {$IFDEF WINDOWS} + '.bat'{$ENDIF})]);                                          {noi18n}
      if tool = '' then
      begin
        SubDirs(JoinP(sdk, 'cmdline-tools'), cmdl);                                    {noi18n}
        for c in cmdl do
          if tool = '' then
            tool := FirstFile([JoinP(JoinP(sdk, 'cmdline-tools'), c) + PathDelim + 'bin' + PathDelim + 'sdkmanager'   {noi18n}
              {$IFDEF WINDOWS} + '.bat'{$ENDIF}]);                                     {noi18n}
      end;
      if tool = '' then
        tool := FirstFile([JoinP(sdk, 'tools' + PathDelim + 'bin' + PathDelim + 'sdkmanager'   {noi18n}
          {$IFDEF WINDOWS} + '.bat'{$ENDIF})]);                                        {noi18n}
      ndk := JoinP(sdk, 'ndk');                                                        {noi18n}
      SubDirs(ndk, sub);
      for ver in sub do
      begin
        if Cancelled(Cancel) then
          Exit;
        if not ((ver <> '') and (ver[1] in ['0'..'9'])) then
          Continue;
        it := NewItem(skAndroidNdk, 'Android NDK', ver, JoinP(ndk, ver), 'sdkmanager', Cancel);   {noi18n}
        if SafeToken(ver) then
        begin
          it.RemoveCmd := 'sdkmanager --uninstall "ndk;' + ver + '"';                  {noi18n}
          if tool <> '' then
          begin
            it.RemoveExe := tool;
            it.RemoveArgs := Arr(['--sdk_root=' + sdk, '--uninstall', 'ndk;' + ver]);   {noi18n}
            it.Note := _('Xem ndkVersion trong build.gradle của dự án trước khi gỡ.');
          end
          else
            it.Note := _('Chưa có Android SDK Command-line Tools – gỡ trong Android Studio › SDK Manager › SDK Tools › NDK (Show Package Details).');
        end;
        Push(L, it);
      end;
    end;
  finally
    roots.Free;
    sub.Free;
    cmdl.Free;
  end;
end;

{ ---------- Rust ---------- }

procedure FindRust(var L: TSdkItems; Cancel: PBoolean);
var
  root, base, cur, ln, tool, name: string;
  sub: TStringList;
  i, q1, q2: Integer;
  it: TSdkItem;
begin
  sub := TStringList.Create;
  try
    root := EnvOr('RUSTUP_HOME', JoinP(HomeDir, '.rustup'));                           {noi18n}
    base := JoinP(root, 'toolchains');                                                 {noi18n}
    SubDirs(base, sub);
    if sub.Count = 0 then
      Exit;
    cur := EnvUtf8('RUSTUP_TOOLCHAIN');                                                {noi18n}
    if (cur = '') and FileExists(JoinP(root, 'settings.toml')) then                    {noi18n}
      with TStringList.Create do
      try
        try
          LoadFromFile(JoinP(root, 'settings.toml'));                                  {noi18n}
        except
        end;
        for i := 0 to Count - 1 do
        begin
          ln := Trim(Strings[i]);
          if AnsiStartsStr('default_toolchain', ln) then                               {noi18n}
          begin
            q1 := Pos('"', ln);
            q2 := RPos('"', ln);
            if (q1 > 0) and (q2 > q1) then
              cur := Copy(ln, q1 + 1, q2 - q1 - 1);
            Break;
          end;
        end;
      finally
        Free;
      end;
    tool := FindTool('rustup');                                                        {noi18n}
    if tool = '' then
      tool := FirstFile([JoinP(EnvOr('CARGO_HOME', JoinP(HomeDir, '.cargo')), 'bin' + PathDelim + ExeName('rustup'))]);   {noi18n}
    for name in sub do
    begin
      if Cancelled(Cancel) then
        Exit;
      it := NewItem(skRust, 'Rust toolchain', name, JoinP(base, name), 'rustup', Cancel);   {noi18n}
      // "stable" trong settings.toml khớp "stable-x86_64-unknown-linux-gnu"
      it.Current := (cur <> '') and ((name = cur) or AnsiStartsStr(cur + '-', name));
      if SafeToken(name) then
      begin
        it.RemoveCmd := 'rustup toolchain uninstall ' + name;                          {noi18n}
        if tool <> '' then
        begin
          it.RemoveExe := tool;
          it.RemoveArgs := Arr(['toolchain', 'uninstall', name]);                      {noi18n}
        end
        else
          it.Note := _('Không tìm thấy rustup – mở cửa sổ dòng lệnh và chạy lệnh trên.');
      end;
      Push(L, it);
    end;
  finally
    sub.Free;
  end;
end;

{ ---------- gợi ý ---------- }

function GroupKey(const It: TSdkItem): string;
var
  v, tail, s: string;
  nums: TNums;
  i: Integer;
begin
  v := It.Version;
  case It.Kind of
    skDotnet: Result := LineKey(v, 2, False);          // 8.0.1xx / 8.0.4xx → dòng 8.0
    skNode: Result := LineKey(v, 1, False);            // v18.x
    skPython: Result := LineKey(v, 2, False);          // 3.11.x
    skJava: Result := LineKey(v, 1, True);             // 17.x (giữ tên nhà phát hành trong phần chữ)
    skAndroidNdk: Result := LineKey(v, 1, False);      // 25.x
    skRust:
      begin
        // "1.70.0-x86_64-unknown-linux-gnu" → dòng 1.70 + bộ ba đích; kênh (stable / nightly) không xếp dòng
        VerSplit(v, nums, tail);
        if (Length(nums) >= 2) and (v[1] in ['0'..'9']) then
        begin
          s := '';
          for i := 0 to 1 do
            s := s + IntToStr(nums[i]) + '.';
          i := Pos('-', v);
          if i > 0 then
            Result := s + '|' + Copy(v, i, MaxInt)
          else
            Result := s + '|';
        end
        else
          Result := '';
      end;
  else
    Result := '';
  end;
  if Result <> '' then
    Result := IntToStr(Ord(It.Kind)) + '|' + It.Name + '|' + ExtractFileDir(It.Path) + '|' + Result;
end;

procedure Mark(var L: TSdkItems);
var
  i, j: Integer;
  ki, kj: string;
  keys: TStringArray;
begin
  SetLength(keys, Length(L));
  for i := 0 to High(L) do
    keys[i] := GroupKey(L[i]);
  for i := 0 to High(L) do
  begin
    ki := keys[i];
    L[i].Newest := True;
    if ki = '' then
      Continue;
    for j := 0 to High(L) do
    begin
      kj := keys[j];
      if (j <> i) and (kj = ki) and (VerCmp(L[j].Version, L[i].Version) > 0) then
      begin
        L[i].Newest := False;
        Break;
      end;
    end;
    L[i].Suggest := not L[i].Newest and not L[i].Current;
  end;
end;

procedure SortItems(var L: TSdkItems);
var
  i, j: Integer;
  t: TSdkItem;

  function Before(const A, B: TSdkItem): Boolean;
  begin
    if A.Kind <> B.Kind then
      Exit(Ord(A.Kind) < Ord(B.Kind));
    if A.Name <> B.Name then
      Exit(CompareText(A.Name, B.Name) < 0);
    Result := VerCmp(A.Version, B.Version) > 0;     // mới trước
  end;

begin
  for i := 1 to High(L) do
  begin
    t := L[i];
    j := i - 1;
    while (j >= 0) and Before(t, L[j]) do
    begin
      L[j + 1] := L[j];
      Dec(j);
    end;
    L[j + 1] := t;
  end;
end;

function ListSdks(Cancel: PBoolean): TSdkItems;
begin
  Result := nil;
  try FindDotnet(Result, Cancel); except end;
  if Cancelled(Cancel) then Exit;
  try FindNvm(Result, Cancel); except end;
  if Cancelled(Cancel) then Exit;
  try FindPyenv(Result, Cancel); except end;
  if Cancelled(Cancel) then Exit;
  try FindJava(Result, Cancel); except end;
  if Cancelled(Cancel) then Exit;
  try FindNdk(Result, Cancel); except end;
  if Cancelled(Cancel) then Exit;
  try FindRust(Result, Cancel); except end;
  Mark(Result);
  SortItems(Result);
end;

{ ---------- gỡ ---------- }

function RemoveSdk(const It: TSdkItem; out Err: string): Boolean;
var
  p: TProcess;
  a, outp, buf: string;
  n: Integer;
  t: QWord;
  timedOut: Boolean;
begin
  Result := False;
  Err := '';
  if It.Current then
  begin
    Err := _('Đây là bản đang dùng – đổi bản mặc định trước rồi mới gỡ.');
    Exit;
  end;
  if (It.RemoveExe = '') or not FileExists(It.RemoveExe) then
  begin
    Err := _('Không có công cụ gỡ chính thức trên máy – làm theo hướng dẫn trong ghi chú.');
    Exit;
  end;
  if not DirectoryExists(It.Path) then
  begin
    Err := _('Thư mục phiên bản này không còn nữa.');
    Exit;
  end;
  outp := '';
  timedOut := False;
  p := TProcess.Create(nil);
  try
    p.Executable := It.RemoveExe;
    for a in It.RemoveArgs do
      p.Parameters.Add(a);
    p.Options := [poUsePipes, poStderrToOutPut, poNoConsole];
    p.ShowWindow := swoHIDE;
    try
      p.Execute;
    except
      on E: Exception do
      begin
        Err := E.Message;
        Exit;
      end;
    end;
    // không ai trả lời câu hỏi → đóng đầu vào để công cụ không chờ mãi
    try
      p.CloseInput;
    except
    end;
    t := GetTickCount64;
    repeat
      n := p.Output.NumBytesAvailable;
      if n > 0 then
      begin
        SetLength(buf, n);
        n := p.Output.Read(buf[1], n);
        if n > 0 then
          outp := outp + Copy(buf, 1, n);
        if Length(outp) > 65536 then
          Delete(outp, 1, Length(outp) - 32768);
      end
      else if p.Running then
        Sleep(30);
      if p.Running and (GetTickCount64 - t > REMOVE_MS) then
      begin
        p.Terminate(124);
        timedOut := True;
        Break;
      end;
    until (not p.Running) and (p.Output.NumBytesAvailable = 0);
    if timedOut then
    begin
      Err := _('Lệnh gỡ chạy quá 10 phút nên đã dừng.');
      Exit;
    end;
    outp := Trim(outp);
    if Length(outp) > 600 then
      outp := '…' + Copy(outp, Length(outp) - 600, MaxInt);
    if p.ExitCode <> 0 then
    begin
      Err := Format(_('Lệnh gỡ báo lỗi (mã %d): %s'), [p.ExitCode, outp]);
      Exit;
    end;
  finally
    p.Free;
  end;
  if DirectoryExists(It.Path) then
  begin
    Err := _('Lệnh gỡ đã chạy xong nhưng thư mục vẫn còn: ') + outp;
    Exit;
  end;
  Result := True;
end;

function SdkKindName(K: TSdkKind): string;
begin
  case K of
    skDotnet: Result := '.NET SDK';                 {noi18n}
    skNode: Result := 'Node.js';                    {noi18n}
    skPython: Result := 'Python';                   {noi18n}
    skJava: Result := 'Java (JDK)';                 {noi18n}
    skAndroidNdk: Result := 'Android NDK';          {noi18n}
    skRust: Result := 'Rust';                       {noi18n}
  else
    Result := '';
  end;
end;

end.
